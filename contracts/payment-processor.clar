;; Payment Processor Contract
;; Business banking platform for merchant account management with payment processing and chargeback handling

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-already-exists (err u105))

;; Data Variables
(define-data-var transaction-nonce uint u0)
(define-data-var chargeback-nonce uint u0)

;; Data Maps
(define-map merchant-accounts
    { merchant: principal }
    {
        balance: uint,
        total-processed: uint,
        total-chargebacks: uint,
        account-status: (string-ascii 20),
        created-at: uint
    }
)

(define-map transactions
    { transaction-id: uint }
    {
        merchant: principal,
        amount: uint,
        fee: uint,
        status: (string-ascii 20),
        timestamp: uint
    }
)

(define-map chargebacks
    { chargeback-id: uint }
    {
        transaction-id: uint,
        merchant: principal,
        amount: uint,
        reason: (string-ascii 100),
        status: (string-ascii 20),
        filed-at: uint
    }
)

;; Public Functions

(define-public (create-merchant-account)
    (let
        (
            (existing-account (map-get? merchant-accounts { merchant: tx-sender }))
        )
        (asserts! (is-none existing-account) err-already-exists)
        (map-set merchant-accounts
            { merchant: tx-sender }
            {
                balance: u0,
                total-processed: u0,
                total-chargebacks: u0,
                account-status: "active",
                created-at: burn-block-height
            }
        )
        (ok true)
    )
)

(define-public (process-payment (merchant principal) (amount uint))
    (let
        (
            (transaction-id (var-get transaction-nonce))
            (fee (/ (* amount u3) u100))
            (net-amount (- amount fee))
            (merchant-account (unwrap! (map-get? merchant-accounts { merchant: merchant }) err-not-found))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (is-eq (get account-status merchant-account) "active") err-unauthorized)
        (map-set transactions
            { transaction-id: transaction-id }
            {
                merchant: merchant,
                amount: amount,
                fee: fee,
                status: "completed",
                timestamp: burn-block-height
            }
        )
        (map-set merchant-accounts
            { merchant: merchant }
            (merge merchant-account {
                balance: (+ (get balance merchant-account) net-amount),
                total-processed: (+ (get total-processed merchant-account) amount)
            })
        )
        (var-set transaction-nonce (+ transaction-id u1))
        (ok transaction-id)
    )
)

(define-public (file-chargeback (transaction-id uint) (reason (string-ascii 100)))
    (let
        (
            (chargeback-id (var-get chargeback-nonce))
            (transaction-data (unwrap! (map-get? transactions { transaction-id: transaction-id }) err-not-found))
            (merchant (get merchant transaction-data))
            (amount (get amount transaction-data))
            (merchant-account (unwrap! (map-get? merchant-accounts { merchant: merchant }) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set chargebacks
            { chargeback-id: chargeback-id }
            {
                transaction-id: transaction-id,
                merchant: merchant,
                amount: amount,
                reason: reason,
                status: "pending",
                filed-at: burn-block-height
            }
        )
        (map-set merchant-accounts
            { merchant: merchant }
            (merge merchant-account {
                total-chargebacks: (+ (get total-chargebacks merchant-account) u1)
            })
        )
        (var-set chargeback-nonce (+ chargeback-id u1))
        (ok chargeback-id)
    )
)

(define-public (resolve-chargeback (chargeback-id uint) (approved bool))
    (let
        (
            (chargeback-data (unwrap! (map-get? chargebacks { chargeback-id: chargeback-id }) err-not-found))
            (merchant (get merchant chargeback-data))
            (amount (get amount chargeback-data))
            (merchant-account (unwrap! (map-get? merchant-accounts { merchant: merchant }) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (if approved
            (begin
                (asserts! (>= (get balance merchant-account) amount) err-insufficient-balance)
                (map-set merchant-accounts
                    { merchant: merchant }
                    (merge merchant-account {
                        balance: (- (get balance merchant-account) amount)
                    })
                )
                (map-set chargebacks
                    { chargeback-id: chargeback-id }
                    (merge chargeback-data { status: "approved" })
                )
            )
            (map-set chargebacks
                { chargeback-id: chargeback-id }
                (merge chargeback-data { status: "denied" })
            )
        )
        (ok true)
    )
)

(define-public (withdraw-balance (amount uint))
    (let
        (
            (merchant-account (unwrap! (map-get? merchant-accounts { merchant: tx-sender }) err-not-found))
        )
        (asserts! (>= (get balance merchant-account) amount) err-insufficient-balance)
        (map-set merchant-accounts
            { merchant: tx-sender }
            (merge merchant-account {
                balance: (- (get balance merchant-account) amount)
            })
        )
        (ok true)
    )
)

;; Read-only Functions

(define-read-only (get-merchant-account (merchant principal))
    (ok (map-get? merchant-accounts { merchant: merchant }))
)

(define-read-only (get-transaction (transaction-id uint))
    (ok (map-get? transactions { transaction-id: transaction-id }))
)

(define-read-only (get-chargeback (chargeback-id uint))
    (ok (map-get? chargebacks { chargeback-id: chargeback-id }))
)

(define-read-only (get-merchant-balance (merchant principal))
    (ok (get balance (unwrap! (map-get? merchant-accounts { merchant: merchant }) err-not-found)))
)

