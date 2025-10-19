;; title: TaxEscrow
;; version: 1.0.0
;; summary: Multi-signature wallet for tax dispute funds
;; description: A smart contract that holds tax dispute funds requiring approval from both taxpayer and IRS agent before release

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-escrow-not-found (err u102))
(define-constant err-already-approved (err u103))
(define-constant err-insufficient-approvals (err u104))
(define-constant err-already-released (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-insufficient-funds (err u107))
(define-constant err-escrow-exists (err u108))

;; data vars
(define-data-var escrow-nonce uint u0)

;; data maps
(define-map escrows
    uint
    {
        taxpayer: principal,
        irs-agent: principal,
        amount: uint,
        taxpayer-approved: bool,
        irs-agent-approved: bool,
        released: bool,
        created-at: uint
    }
)

(define-map user-escrows
    principal
    (list 100 uint)
)

;; private functions
(define-private (add-to-user-escrows (user principal) (escrow-id uint))
    (let
        (
            (current-escrows (default-to (list) (map-get? user-escrows user)))
        )
        (map-set user-escrows user (unwrap-panic (as-max-len? (append current-escrows escrow-id) u100)))
    )
)

;; read only functions
(define-read-only (get-escrow (escrow-id uint))
    (map-get? escrows escrow-id)
)

(define-read-only (get-user-escrows (user principal))
    (default-to (list) (map-get? user-escrows user))
)

(define-read-only (get-escrow-nonce)
    (var-get escrow-nonce)
)

(define-read-only (is-fully-approved (escrow-id uint))
    (match (map-get? escrows escrow-id)
        escrow-data (and
            (get taxpayer-approved escrow-data)
            (get irs-agent-approved escrow-data)
        )
        false
    )
)

;; public functions

;; Create a new escrow
(define-public (create-escrow (taxpayer principal) (irs-agent principal) (amount uint))
    (let
        (
            (escrow-id (var-get escrow-nonce))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        (map-set escrows escrow-id {
            taxpayer: taxpayer,
            irs-agent: irs-agent,
            amount: amount,
            taxpayer-approved: false,
            irs-agent-approved: false,
            released: false,
            created-at: block-height
        })

        (add-to-user-escrows taxpayer escrow-id)
        (add-to-user-escrows irs-agent escrow-id)

        (var-set escrow-nonce (+ escrow-id u1))
        (ok escrow-id)
    )
)

;; Taxpayer approves release
(define-public (taxpayer-approve (escrow-id uint))
    (let
        (
            (escrow-data (unwrap! (map-get? escrows escrow-id) err-escrow-not-found))
        )
        (asserts! (is-eq tx-sender (get taxpayer escrow-data)) err-not-authorized)
        (asserts! (not (get released escrow-data)) err-already-released)
        (asserts! (not (get taxpayer-approved escrow-data)) err-already-approved)

        (map-set escrows escrow-id (merge escrow-data {taxpayer-approved: true}))
        (ok true)
    )
)

;; IRS agent approves release
(define-public (irs-agent-approve (escrow-id uint))
    (let
        (
            (escrow-data (unwrap! (map-get? escrows escrow-id) err-escrow-not-found))
        )
        (asserts! (is-eq tx-sender (get irs-agent escrow-data)) err-not-authorized)
        (asserts! (not (get released escrow-data)) err-already-released)
        (asserts! (not (get irs-agent-approved escrow-data)) err-already-approved)

        (map-set escrows escrow-id (merge escrow-data {irs-agent-approved: true}))
        (ok true)
    )
)

;; Release funds to taxpayer (requires both approvals)
(define-public (release-funds (escrow-id uint))
    (let
        (
            (escrow-data (unwrap! (map-get? escrows escrow-id) err-escrow-not-found))
        )
        (asserts! (not (get released escrow-data)) err-already-released)
        (asserts! (get taxpayer-approved escrow-data) err-insufficient-approvals)
        (asserts! (get irs-agent-approved escrow-data) err-insufficient-approvals)

        (try! (as-contract (stx-transfer? (get amount escrow-data) tx-sender (get taxpayer escrow-data))))

        (map-set escrows escrow-id (merge escrow-data {released: true}))
        (ok true)
    )
)

;; Revoke taxpayer approval
(define-public (taxpayer-revoke (escrow-id uint))
    (let
        (
            (escrow-data (unwrap! (map-get? escrows escrow-id) err-escrow-not-found))
        )
        (asserts! (is-eq tx-sender (get taxpayer escrow-data)) err-not-authorized)
        (asserts! (not (get released escrow-data)) err-already-released)
        (asserts! (get taxpayer-approved escrow-data) err-not-authorized)

        (map-set escrows escrow-id (merge escrow-data {taxpayer-approved: false}))
        (ok true)
    )
)

;; Revoke IRS agent approval
(define-public (irs-agent-revoke (escrow-id uint))
    (let
        (
            (escrow-data (unwrap! (map-get? escrows escrow-id) err-escrow-not-found))
        )
        (asserts! (is-eq tx-sender (get irs-agent escrow-data)) err-not-authorized)
        (asserts! (not (get released escrow-data)) err-already-released)
        (asserts! (get irs-agent-approved escrow-data) err-not-authorized)

        (map-set escrows escrow-id (merge escrow-data {irs-agent-approved: false}))
        (ok true)
    )
)
