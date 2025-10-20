;; microfinance-lending-platform.clar - Secure microfinance lending and repayment system
;; Enhanced with credit scoring, loan tracking, and repayment verification

;; Error codes
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INVALID_STATE (err u102))
(define-constant ERR_INSUFFICIENT_FUNDS (err u103))
(define-constant ERR_INVALID_INPUT (err u104))
(define-constant ERR_DUPLICATE_ENTRY (err u105))
(define-constant ERR_AMOUNT_EXCEEDS_LIMIT (err u106))
(define-constant ERR_CREDIT_SCORE_TOO_LOW (err u107))

;; Constants
(define-constant LENDER_TYPES {microfinance-org: u1, investor: u2, auditor: u3})
(define-constant LOAN_STATUS {pending: u1, approved: u2, active: u3, repaid: u4, defaulted: u5})
(define-constant MAX_LOAN_AMOUNT u100000000) ;; 100 million STX max per loan
(define-constant MIN_CREDIT_SCORE u300) ;; 3.0 credit score minimum (represented as 300)
(define-constant ZERO_ADDRESS 'SP000000000000000000002Q6VF78)

;; Data variables
(define-data-var platform-admin principal tx-sender)
(define-data-var loan-counter uint u0)
(define-data-var total-loans-issued uint u0)
(define-data-var total-loans-repaid uint u0)
(define-data-var total-platform-funds uint u0)

;; Data maps
(define-map microfinance-lenders principal {
  lender-type: uint,
  verified: bool,
  name: (string-utf8 50),
  active: bool,
  created-at: uint
})

(define-map borrower-profiles principal {
  name: (string-utf8 50),
  credit-score: uint,
  total-borrowed: uint,
  total-repaid: uint,
  active-loans: uint,
  verified: bool,
  created-at: uint
})

(define-map microfinance-loans uint {
  borrower: principal,
  lender: principal,
  principal-amount: uint,
  interest-rate: uint,
  repaid-amount: uint,
  status: uint,
  loan-purpose: (string-utf8 50),
  created-at: uint,
  updated-at: uint
})

(define-map repayment-records {loan-id: uint, payment-id: uint} {
  amount: uint,
  timestamp: uint
})

(define-data-var repayment-counter uint u0)

;; Read-only functions
(define-read-only (get-lender (lender principal))
  (map-get? microfinance-lenders lender))

(define-read-only (get-borrower-profile (borrower principal))
  (map-get? borrower-profiles borrower))

(define-read-only (get-loan (loan-id uint))
  (map-get? microfinance-loans loan-id))

(define-read-only (get-total-loans-issued)
  (var-get total-loans-issued))

(define-read-only (get-total-loans-repaid)
  (var-get total-loans-repaid))

(define-read-only (get-total-platform-funds)
  (var-get total-platform-funds))

;; Helper functions
(define-private (is-admin)
  (is-eq tx-sender (var-get platform-admin)))

(define-private (is-verified-lender)
  (match (get-lender tx-sender)
    lender (and (get verified lender) (get active lender))
    false))

(define-private (validate-string-50 (input (string-utf8 50)))
  (and (> (len input) u0) (<= (len input) u50)))

(define-private (validate-principal-address (input principal))
  (not (is-eq input ZERO_ADDRESS)))

(define-private (validate-amount (amount uint))
  (and (> amount u0) (<= amount MAX_LOAN_AMOUNT)))

(define-private (validate-credit-score (score uint))
  (and (>= score MIN_CREDIT_SCORE) (<= score u1000)))

(define-private (validate-interest-rate (rate uint))
  (and (> rate u0) (<= rate u100)))

;; Public functions
(define-public (register-microfinance-lender (lender-type uint) (name (string-utf8 50)))
  (begin
    (asserts! (and (>= lender-type (get microfinance-org LENDER_TYPES))
                   (<= lender-type (get auditor LENDER_TYPES)))
              ERR_UNAUTHORIZED)
    (asserts! (validate-string-50 name) ERR_INVALID_INPUT)
    (asserts! (is-none (get-lender tx-sender)) ERR_DUPLICATE_ENTRY)
    (map-set microfinance-lenders tx-sender {
      lender-type: lender-type,
      verified: false,
      name: name,
      active: false,
      created-at: stacks-block-height
    })
    (ok true)))

(define-public (register-borrower (name (string-utf8 50)) (initial-credit-score uint))
  (begin
    (asserts! (validate-string-50 name) ERR_INVALID_INPUT)
    (asserts! (validate-credit-score initial-credit-score) ERR_INVALID_INPUT)
    (asserts! (is-none (get-borrower-profile tx-sender)) ERR_DUPLICATE_ENTRY)
    (map-set borrower-profiles tx-sender {
      name: name,
      credit-score: initial-credit-score,
      total-borrowed: u0,
      total-repaid: u0,
      active-loans: u0,
      verified: false,
      created-at: stacks-block-height
    })
    (ok true)))

(define-public (fund-lending-pool (amount uint))
  (begin
    (asserts! (is-verified-lender) ERR_UNAUTHORIZED)
    (asserts! (validate-amount amount) ERR_INVALID_INPUT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set total-platform-funds (+ (var-get total-platform-funds) amount))
    (ok true)))

(define-public (request-microfinance-loan (lender principal) (amount uint) (interest-rate uint) (purpose (string-utf8 50)))
  (let ((borrower-profile (unwrap! (get-borrower-profile tx-sender) ERR_NOT_FOUND)))
    (asserts! (validate-principal-address lender) ERR_INVALID_INPUT)
    (asserts! (validate-amount amount) ERR_INVALID_INPUT)
    (asserts! (validate-interest-rate interest-rate) ERR_INVALID_INPUT)
    (asserts! (validate-string-50 purpose) ERR_INVALID_INPUT)
    (asserts! (>= (get credit-score borrower-profile) MIN_CREDIT_SCORE) ERR_CREDIT_SCORE_TOO_LOW)
    (let ((loan-id (+ (var-get loan-counter) u1)))
      (var-set loan-counter loan-id)
      (map-set microfinance-loans loan-id {
        borrower: tx-sender,
        lender: lender,
        principal-amount: amount,
        interest-rate: interest-rate,
        repaid-amount: u0,
        status: (get pending LOAN_STATUS),
        loan-purpose: purpose,
        created-at: stacks-block-height,
        updated-at: stacks-block-height
      })
      (ok loan-id))))

(define-public (approve-microfinance-loan (loan-id uint))
  (let ((loan (unwrap! (get-loan loan-id) ERR_NOT_FOUND)))
    (asserts! (is-eq tx-sender (get lender loan)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status loan) (get pending LOAN_STATUS)) ERR_INVALID_STATE)
    (asserts! (>= (var-get total-platform-funds) (get principal-amount loan)) ERR_INSUFFICIENT_FUNDS)
    (map-set microfinance-loans loan-id
      (merge loan {
        status: (get approved LOAN_STATUS),
        updated-at: stacks-block-height
      }))
    (ok true)))

(define-public (disburse-microfinance-loan (loan-id uint))
  (let ((loan (unwrap! (get-loan loan-id) ERR_NOT_FOUND))
        (borrower-profile (unwrap! (get-borrower-profile (get borrower loan)) ERR_NOT_FOUND)))
    (asserts! (is-eq tx-sender (get lender loan)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status loan) (get approved LOAN_STATUS)) ERR_INVALID_STATE)
    
    ;; Update loan record
    (map-set microfinance-loans loan-id
      (merge loan {
        status: (get active LOAN_STATUS),
        updated-at: stacks-block-height
      }))
    
    ;; Update borrower profile
    (map-set borrower-profiles (get borrower loan)
      (merge borrower-profile {
        total-borrowed: (+ (get total-borrowed borrower-profile) (get principal-amount loan)),
        active-loans: (+ (get active-loans borrower-profile) u1)
      }))
    
    ;; Update platform funds
    (var-set total-platform-funds (- (var-get total-platform-funds) (get principal-amount loan)))
    (var-set total-loans-issued (+ (var-get total-loans-issued) u1))
    (ok true)))

(define-public (make-loan-repayment (loan-id uint) (amount uint))
  (let ((loan (unwrap! (get-loan loan-id) ERR_NOT_FOUND))
        (borrower-profile (unwrap! (get-borrower-profile (get borrower loan)) ERR_NOT_FOUND)))
    (asserts! (is-eq tx-sender (get borrower loan)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status loan) (get active LOAN_STATUS)) ERR_INVALID_STATE)
    (asserts! (validate-amount amount) ERR_INVALID_INPUT)
    (asserts! (<= amount (- (get principal-amount loan) (get repaid-amount loan))) ERR_AMOUNT_EXCEEDS_LIMIT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update loan record
    (let ((new-repaid (+ (get repaid-amount loan) amount))
          (total-owed (get principal-amount loan)))
      (map-set microfinance-loans loan-id
        (merge loan {
          repaid-amount: new-repaid,
          status: (if (is-eq new-repaid total-owed) (get repaid LOAN_STATUS) (get active LOAN_STATUS)),
          updated-at: stacks-block-height
        }))
      
      ;; Update borrower profile
      (map-set borrower-profiles (get borrower loan)
        (merge borrower-profile {
          total-repaid: (+ (get total-repaid borrower-profile) amount),
          active-loans: (if (is-eq new-repaid total-owed) (- (get active-loans borrower-profile) u1) (get active-loans borrower-profile))
        }))
      
      ;; Log repayment
      (let ((payment-id (+ (var-get repayment-counter) u1)))
        (var-set repayment-counter payment-id)
        (map-set repayment-records {loan-id: loan-id, payment-id: payment-id} {
          amount: amount,
          timestamp: stacks-block-height
        })
        (if (is-eq new-repaid total-owed)
          (var-set total-loans-repaid (+ (var-get total-loans-repaid) u1))
          true)
        (ok true)))))

(define-public (mark-loan-defaulted (loan-id uint))
  (let ((loan (unwrap! (get-loan loan-id) ERR_NOT_FOUND)))
    (asserts! (is-eq tx-sender (get lender loan)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status loan) (get active LOAN_STATUS)) ERR_INVALID_STATE)
    (map-set microfinance-loans loan-id
      (merge loan {
        status: (get defaulted LOAN_STATUS),
        updated-at: stacks-block-height
      }))
    (ok true)))

;; Admin functions
(define-public (verify-microfinance-lender (lender principal))
  (begin
    (asserts! (is-admin) ERR_UNAUTHORIZED)
    (asserts! (validate-principal-address lender) ERR_INVALID_INPUT)
    (let ((lender-data (unwrap! (get-lender lender) ERR_NOT_FOUND)))
      (map-set microfinance-lenders lender (merge lender-data {verified: true}))
      (ok true))))

(define-public (activate-microfinance-lender (lender principal))
  (begin
    (asserts! (is-admin) ERR_UNAUTHORIZED)
    (asserts! (validate-principal-address lender) ERR_INVALID_INPUT)
    (let ((lender-data (unwrap! (get-lender lender) ERR_NOT_FOUND)))
      (asserts! (get verified lender-data) ERR_INVALID_STATE)
      (map-set microfinance-lenders lender (merge lender-data {active: true}))
      (ok true))))

(define-public (verify-borrower (borrower principal))
  (begin
    (asserts! (is-admin) ERR_UNAUTHORIZED)
    (asserts! (validate-principal-address borrower) ERR_INVALID_INPUT)
    (let ((borrower-data (unwrap! (get-borrower-profile borrower) ERR_NOT_FOUND)))
      (map-set borrower-profiles borrower (merge borrower-data {verified: true}))
      (ok true))))

(define-public (update-borrower-credit-score (borrower principal) (new-score uint))
  (begin
    (asserts! (is-admin) ERR_UNAUTHORIZED)
    (asserts! (validate-principal-address borrower) ERR_INVALID_INPUT)
    (asserts! (validate-credit-score new-score) ERR_INVALID_INPUT)
    (let ((borrower-data (unwrap! (get-borrower-profile borrower) ERR_NOT_FOUND)))
      (map-set borrower-profiles borrower (merge borrower-data {credit-score: new-score}))
      (ok true))))

(define-public (transfer-platform-admin (new-admin principal))
  (begin
    (asserts! (is-admin) ERR_UNAUTHORIZED)
    (asserts! (validate-principal-address new-admin) ERR_INVALID_INPUT)
    (var-set platform-admin new-admin)
    (ok true)))
