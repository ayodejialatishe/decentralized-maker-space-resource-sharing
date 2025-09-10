;; Tool Credits Smart Contract
;; A credit-based system for managing tool usage in decentralized maker spaces
;; version: 1.0.0
;; summary: Manages credits for tool access and usage tracking
;; description: Implements a fungible token system for maker space resource allocation

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_OWNER_ONLY (err u100))
(define-constant ERR_NOT_TOKEN_OWNER (err u101))
(define-constant ERR_INSUFFICIENT_BALANCE (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_UNAUTHORIZED (err u104))
(define-constant ERR_TRANSFER_FAILED (err u105))
(define-constant ERR_MINT_FAILED (err u106))
(define-constant ERR_BURN_FAILED (err u107))
(define-constant MAX_SUPPLY u1000000000) ;; 1 billion credits max

;; Data variables
(define-data-var total-supply uint u0)
(define-data-var contract-initialized bool false)
(define-data-var paused bool false)

;; Data maps
(define-map credit-balances principal uint)
(define-map approved-operators principal bool)
(define-map allowances { owner: principal, spender: principal } uint)
(define-map admin-addresses principal bool)

;; Events
(define-private (emit-mint (recipient principal) (amount uint))
  (print {
    event: "credit-mint",
    recipient: recipient,
    amount: amount,
    new-balance: (get-balance recipient),
    total-supply: (var-get total-supply)
  })
)

(define-private (emit-burn (account principal) (amount uint))
  (print {
    event: "credit-burn",
    account: account,
    amount: amount,
    new-balance: (get-balance account),
    total-supply: (var-get total-supply)
  })
)

(define-private (emit-transfer (sender principal) (recipient principal) (amount uint))
  (print {
    event: "credit-transfer",
    sender: sender,
    recipient: recipient,
    amount: amount,
    sender-balance: (get-balance sender),
    recipient-balance: (get-balance recipient)
  })
)

;; Initialize contract
(define-public (initialize)
  (begin
    (asserts! (not (var-get contract-initialized)) (err u200))
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (map-set admin-addresses CONTRACT_OWNER true)
    (var-set contract-initialized true)
    (ok true)
  )
)

;; Administrative functions
(define-public (add-admin (admin principal))
  (begin
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    (map-set admin-addresses admin true)
    (ok true)
  )
)

(define-public (remove-admin (admin principal))
  (begin
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (is-eq admin CONTRACT_OWNER)) ERR_OWNER_ONLY)
    (map-delete admin-addresses admin)
    (ok true)
  )
)

(define-public (pause-contract)
  (begin
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    (var-set paused true)
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    (var-set paused false)
    (ok true)
  )
)

;; Core credit functions
(define-public (mint-credits (recipient principal) (amount uint))
  (begin
    (asserts! (not (var-get paused)) (err u300))
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= (+ (var-get total-supply) amount) MAX_SUPPLY) (err u108))
    
    (let (
      (current-balance (get-balance recipient))
      (new-balance (+ current-balance amount))
      (new-total-supply (+ (var-get total-supply) amount))
    )
      (map-set credit-balances recipient new-balance)
      (var-set total-supply new-total-supply)
      (emit-mint recipient amount)
      (ok amount)
    )
  )
)

(define-public (burn-credits (amount uint))
  (begin
    (asserts! (not (var-get paused)) (err u300))
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    
    (let (
      (current-balance (get-balance tx-sender))
      (new-balance (- current-balance amount))
      (new-total-supply (- (var-get total-supply) amount))
    )
      (asserts! (>= current-balance amount) ERR_INSUFFICIENT_BALANCE)
      (map-set credit-balances tx-sender new-balance)
      (var-set total-supply new-total-supply)
      (emit-burn tx-sender amount)
      (ok amount)
    )
  )
)

(define-public (transfer-credits (recipient principal) (amount uint))
  (begin
    (asserts! (not (var-get paused)) (err u300))
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (not (is-eq tx-sender recipient)) (err u109))
    
    (let (
      (sender-balance (get-balance tx-sender))
      (recipient-balance (get-balance recipient))
      (new-sender-balance (- sender-balance amount))
      (new-recipient-balance (+ recipient-balance amount))
    )
      (asserts! (>= sender-balance amount) ERR_INSUFFICIENT_BALANCE)
      (map-set credit-balances tx-sender new-sender-balance)
      (map-set credit-balances recipient new-recipient-balance)
      (emit-transfer tx-sender recipient amount)
      (ok amount)
    )
  )
)

;; Allowance system for third-party transfers
(define-public (approve (spender principal) (amount uint))
  (begin
    (asserts! (not (var-get paused)) (err u300))
    (asserts! (not (is-eq tx-sender spender)) (err u110))
    
    (map-set allowances { owner: tx-sender, spender: spender } amount)
    (print {
      event: "approval",
      owner: tx-sender,
      spender: spender,
      amount: amount
    })
    (ok amount)
  )
)

(define-public (transfer-from (sender principal) (recipient principal) (amount uint))
  (begin
    (asserts! (not (var-get paused)) (err u300))
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (not (is-eq sender recipient)) (err u109))
    
    (let (
      (allowed-amount (get-allowance sender tx-sender))
      (sender-balance (get-balance sender))
      (recipient-balance (get-balance recipient))
    )
      (asserts! (>= allowed-amount amount) ERR_UNAUTHORIZED)
      (asserts! (>= sender-balance amount) ERR_INSUFFICIENT_BALANCE)
      
      (map-set allowances { owner: sender, spender: tx-sender } (- allowed-amount amount))
      (map-set credit-balances sender (- sender-balance amount))
      (map-set credit-balances recipient (+ recipient-balance amount))
      (emit-transfer sender recipient amount)
      (ok amount)
    )
  )
)

;; Read-only functions
(define-read-only (get-balance (account principal))
  (default-to u0 (map-get? credit-balances account))
)

(define-read-only (get-total-supply)
  (var-get total-supply)
)

(define-read-only (get-allowance (owner principal) (spender principal))
  (default-to u0 (map-get? allowances { owner: owner, spender: spender }))
)

(define-read-only (is-admin (account principal))
  (default-to false (map-get? admin-addresses account))
)

(define-read-only (is-contract-paused)
  (var-get paused)
)

(define-read-only (is-initialized)
  (var-get contract-initialized)
)

(define-read-only (get-contract-info)
  {
    total-supply: (var-get total-supply),
    max-supply: MAX_SUPPLY,
    paused: (var-get paused),
    initialized: (var-get contract-initialized),
    owner: CONTRACT_OWNER
  }
)

;; Emergency functions
(define-public (emergency-mint (recipient principal) (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= (+ (var-get total-supply) amount) MAX_SUPPLY) (err u108))
    
    (let (
      (current-balance (get-balance recipient))
      (new-balance (+ current-balance amount))
      (new-total-supply (+ (var-get total-supply) amount))
    )
      (map-set credit-balances recipient new-balance)
      (var-set total-supply new-total-supply)
      (print {
        event: "emergency-mint",
        recipient: recipient,
        amount: amount,
        executor: tx-sender
      })
      (ok amount)
    )
  )
)

;; Utility functions for batch operations
(define-public (batch-transfer (recipients (list 10 { recipient: principal, amount: uint })))
  (begin
    (asserts! (not (var-get paused)) (err u300))
    (fold batch-transfer-helper recipients (ok u0))
  )
)

(define-private (batch-transfer-helper (transfer-data { recipient: principal, amount: uint }) (previous-result (response uint uint)))
  (match previous-result
    success (transfer-credits (get recipient transfer-data) (get amount transfer-data))
    error (err error)
  )
)

