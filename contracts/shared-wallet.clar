;; shared-wallet.clar
;;
;; This contract implements a simple 2-of-2 multi-signature wallet.
;; It allows two owners to manage a shared pool of STX tokens.
;; Transactions must be proposed by one owner and approved by the other
;; before they can be executed.

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; 
;; Constants
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; 

(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-OWNER (err u101))
(define-constant ERR-INVALID-OWNER (err u102))
(define-constant ERR-TRANSACTION-NOT-FOUND (err u103))
(define-constant ERR-TRANSACTION-ALREADY-APPROVED (err u104))
(define-constant ERR-TRANSACTION-NOT-APPROVED (err u105))
(define-constant ERR-TRANSACTION-ALREADY-EXECUTED (err u106))
(define-constant ERR-TRANSACTION-CANCELLED (err u107))
(define-constant ERR-INSUFFICIENT-FUNDS (err u108))
(define-constant ERR-INVALID-AMOUNT (err u109))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; 
;; Data Variables and Maps
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; 

;; @desc Stores the two owners of the wallet.
(define-data-var owner1 principal 'ST3NCAP02VXT1TYFVTGV38V5EJS9G2AMGB9FWXR8B)
(define-data-var owner2 principal 'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5)

;; @desc A map to store transaction proposals.
;; @key The transaction ID (uint).
;; @value A tuple representing the transaction details.
(define-map transactions
  uint
  {
    proposer: principal,
    recipient: principal,
    amount: uint,
    approved-by-owner1: bool,
    approved-by-owner2: bool,
    executed: bool,
    cancelled: bool,
  }
)

;; @desc A counter for the next transaction ID.
(define-data-var next-tx-id uint u0)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; 
;; Private Functions
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; 

;; @desc Checks if a given principal is an owner of the wallet.
;; @param user The principal to check.
;; @returns bool
(define-private (is-owner (user principal))
  (or (is-eq user (var-get owner1)) (is-eq user (var-get owner2)))
)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; 
;; Public Functions
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; 

;; @desc Initializes the shared wallet with two owners.
;; @param o1 The principal of the first owner.
;; @param o2 The principal of the second owner.
;; @returns (ok bool) or (err uint)
(define-public (create-wallet
    (o1 principal)
    (o2 principal)
  )
  (begin
    (asserts! (is-eq tx-sender (var-get owner1)) ERR-OWNER-ONLY)
    (asserts! (not (is-eq o1 o2)) ERR-INVALID-OWNER)
    (var-set owner1 o1)
    (var-set owner2 o2)
    (ok true)
  )
)

;; @desc Proposes a new transaction to send STX from the wallet.
;; @param recipient The principal to receive the STX.
;; @param amount The amount of STX to send.
;; @returns (ok uint) or (err uint)
(define-public (send-transaction
    (recipient principal)
    (amount uint)
  )
  (begin
    (asserts! (is-owner tx-sender) ERR-NOT-OWNER)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (let ((tx-id (var-get next-tx-id)))
      (map-set transactions tx-id {
        proposer: tx-sender,
        recipient: recipient,
        amount: amount,
        approved-by-owner1: (is-eq tx-sender (var-get owner1)),
        approved-by-owner2: (is-eq tx-sender (var-get owner2)),
        executed: false,
        cancelled: false,
      })
      (var-set next-tx-id (+ tx-id u1))
      (ok tx-id)
    )
  )
)

;; @desc Approves a pending transaction.
;; @param tx-id The ID of the transaction to approve.
;; @returns (ok bool) or (err uint)
(define-public (approve-transaction (tx-id uint))
  (begin
    (asserts! (is-owner tx-sender) ERR-NOT-OWNER)
    (match (map-get? transactions tx-id)
      tx (begin
        (asserts! (not (get executed tx)) ERR-TRANSACTION-ALREADY-EXECUTED)
        (asserts! (not (get cancelled tx)) ERR-TRANSACTION-CANCELLED)
        (let (
            (is-o1 (is-eq tx-sender (var-get owner1)))
            (is-o2 (is-eq tx-sender (var-get owner2)))
            (approved1 (get approved-by-owner1 tx))
            (approved2 (get approved-by-owner2 tx))
          )
          (asserts! (or (not (and is-o1 approved1)) (not (and is-o2 approved2)))
            ERR-TRANSACTION-ALREADY-APPROVED
          )
          (map-set transactions tx-id
            (merge tx {
              approved-by-owner1: (or approved1 is-o1),
              approved-by-owner2: (or approved2 is-o2),
            })
          )
          (ok true)
        )
      )
      ERR-TRANSACTION-NOT-FOUND
    )
  )
)

;; @desc Executes an approved transaction.
;; @param tx-id The ID of the transaction to execute.
;; @returns (ok bool) or (err uint)
(define-public (execute-transaction (tx-id uint))
  (begin
    (asserts! (is-owner tx-sender) ERR-NOT-OWNER)
    (match (map-get? transactions tx-id)
      tx (begin
        (asserts! (get approved-by-owner1 tx) ERR-TRANSACTION-NOT-APPROVED)
        (asserts! (get approved-by-owner2 tx) ERR-TRANSACTION-NOT-APPROVED)
        (asserts! (not (get executed tx)) ERR-TRANSACTION-ALREADY-EXECUTED)
        (asserts! (not (get cancelled tx)) ERR-TRANSACTION-CANCELLED)
        (asserts! (>= (stx-get-balance (as-contract tx-sender)) (get amount tx))
          ERR-INSUFFICIENT-FUNDS
        )
        (try! (as-contract (stx-transfer? (get amount tx) (as-contract tx-sender) (get recipient tx))))
        (map-set transactions tx-id (merge tx { executed: true }))
        (ok true)
      )
      ERR-TRANSACTION-NOT-FOUND
    )
  )
)

;; @desc Cancels a pending transaction.
;; @param tx-id The ID of the transaction to cancel.
;; @returns (ok bool) or (err uint)
(define-public (cancel-transaction (tx-id uint))
  (begin
    (asserts! (is-owner tx-sender) ERR-NOT-OWNER)
    (match (map-get? transactions tx-id)
      tx (begin
        (asserts! (is-eq (get proposer tx) tx-sender) ERR-OWNER-ONLY)
        (asserts! (not (get executed tx)) ERR-TRANSACTION-ALREADY-EXECUTED)
        (map-set transactions tx-id (merge tx { cancelled: true }))
        (ok true)
      )
      ERR-TRANSACTION-NOT-FOUND
    )
  )
)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; 
;; Read-Only Functions
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; 

;; @desc Gets the balance of the wallet.
;; @returns (ok uint)
(define-read-only (get-balance)
  (ok (stx-get-balance (as-contract tx-sender)))
)

;; @desc Public function to check if a given principal is an owner of the wallet.
;; @param user The principal to check.
;; @returns (ok bool)
(define-read-only (check-is-owner (user principal))
  (ok (is-owner user))
)

;; @desc Gets the details of a specific transaction.
;; @param tx-id The ID of the transaction.
;; @returns (ok (optional { ... }))
(define-read-only (get-transaction-details (tx-id uint))
  (ok (map-get? transactions tx-id))
)

;; @desc Gets a list of all pending transaction IDs.
;; @returns (ok (list uint))
(define-read-only (get-pending-transactions)
  (let ((limit (var-get next-tx-id)))
    (ok (fold check-pending-tx (list u0 u1 u2 u3 u4 u5 u6 u7 u8 u9) (list)))
  )
)

;; Helper function to check if transaction is pending
(define-private (check-pending-tx
    (tx-id uint)
    (acc (list 10 uint))
  )
  (match (map-get? transactions tx-id)
    tx (if (and
        (not (get executed tx))
        (not (get cancelled tx))
        (< tx-id (var-get next-tx-id))
      )
      (unwrap-panic (as-max-len? (append acc tx-id) u10))
      acc
    )
    acc
  )
)
