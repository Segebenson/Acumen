;; Acumen - Decentralized Credit Scoring and Reputation-Based Lending Protocol
;; A novel DeFi primitive enabling uncollateralized lending based on on-chain reputation

;; ========================================
;; Constants and Error Codes
;; ========================================

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_ALREADY_EXISTS (err u101))
(define-constant ERR_NOT_FOUND (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_INSUFFICIENT_SCORE (err u104))
(define-constant ERR_LOAN_ACTIVE (err u105))
(define-constant ERR_LOAN_NOT_ACTIVE (err u106))
(define-constant ERR_PAYMENT_OVERDUE (err u107))
(define-constant ERR_INSUFFICIENT_BALANCE (err u108))
(define-constant ERR_INVALID_PARAMETER (err u109))
(define-constant ERR_COOLDOWN_ACTIVE (err u110))
(define-constant ERR_STAKE_LOCKED (err u111))

;; Protocol Parameters
(define-constant MIN_CREDIT_SCORE u300)
(define-constant MAX_CREDIT_SCORE u850)
(define-constant INITIAL_CREDIT_SCORE u500)
(define-constant BASE_INTEREST_RATE u500) ;; 5% in basis points
(define-constant BLOCKS_PER_DAY u144)
(define-constant LOAN_TERM_DAYS u30)
(define-constant GRACE_PERIOD_BLOCKS u288) ;; 2 days
(define-constant STAKE_LOCK_PERIOD u4320) ;; 30 days
(define-constant MIN_STAKE_AMOUNT u1000000) ;; 1 STX

;; ========================================
;; Data Variables
;; ========================================

(define-data-var protocol-active bool true)
(define-data-var total-loans-issued uint u0)
(define-data-var total-volume uint u0)
(define-data-var treasury-balance uint u0)
(define-data-var protocol-fee-bps uint u50) ;; 0.5%

;; ========================================
;; Data Maps
;; ========================================

;; Credit Profile Storage
(define-map credit-profiles
    principal
    {
        score: uint,
        total-borrowed: uint,
        total-repaid: uint,
        loans-completed: uint,
        defaults: uint,
        last-updated: uint,
        reputation-stake: uint,
        stake-locked-until: uint
    }
)

;; Active Loans
(define-map active-loans
    {borrower: principal, loan-id: uint}
    {
        amount: uint,
        interest-rate: uint,
        due-block: uint,
        total-due: uint,
        paid-amount: uint,
        status: (string-ascii 20),
        created-at: uint
    }
)

;; Loan Counter per User
(define-map user-loan-counter principal uint)

;; Reputation Actions - tracks positive behaviors
(define-map reputation-actions
    {user: principal, action-type: (string-ascii 30)}
    uint
)

;; Liquidity Pool - lenders provide liquidity
(define-map liquidity-providers
    principal
    {
        amount: uint,
        earnings: uint,
        joined-at: uint
    }
)

(define-data-var total-liquidity uint u0)

;; Protocol Governance Parameters
(define-map governance-params
    (string-ascii 30)
    uint
)

;; ========================================
;; Private Helper Functions
;; ========================================

;; Calculate interest rate based on credit score
;; Higher score = lower rate
(define-private (calculate-interest-rate (score uint))
    (let
        (
            (score-factor (if (>= score u700)
                u250  ;; 2.5% for excellent credit
                (if (>= score u600)
                    u400  ;; 4% for good credit
                    (if (>= score u500)
                        u600  ;; 6% for fair credit
                        u800  ;; 8% for poor credit
                    )
                )
            ))
        )
        score-factor
    )
)

;; Calculate maximum loan amount based on credit score and reputation stake
(define-private (calculate-max-loan (score uint) (stake uint))
    (let
        (
            (base-limit (if (>= score u700)
                u10000000  ;; 10 STX
                (if (>= score u600)
                    u5000000   ;; 5 STX
                    (if (>= score u500)
                        u2000000   ;; 2 STX
                        u1000000   ;; 1 STX
                    )
                )
            ))
            (stake-multiplier (/ (* stake u2) u1000000)) ;; 2x stake amount
        )
        (+ base-limit (* stake-multiplier u1000000))
    )
)

;; Calculate total amount due including interest
(define-private (calculate-total-due (principal-amount uint) (interest-rate uint))
    (let
        (
            (interest (/ (* principal-amount interest-rate) u10000))
        )
        (+ principal-amount interest)
    )
)

;; Update credit score based on action
(define-private (adjust-credit-score (current-score uint) (adjustment int))
    (let
        (
            (new-score-int (+ (to-int current-score) adjustment))
            (bounded-score (if (< new-score-int (to-int MIN_CREDIT_SCORE))
                MIN_CREDIT_SCORE
                (if (> new-score-int (to-int MAX_CREDIT_SCORE))
                    MAX_CREDIT_SCORE
                    (to-uint new-score-int)
                )
            ))
        )
        bounded-score
    )
)

;; ========================================
;; Read-Only Functions
;; ========================================

(define-read-only (get-credit-profile (user principal))
    (ok (map-get? credit-profiles user))
)

(define-read-only (get-credit-score (user principal))
    (ok (get score (default-to 
        {
            score: INITIAL_CREDIT_SCORE,
            total-borrowed: u0,
            total-repaid: u0,
            loans-completed: u0,
            defaults: u0,
            last-updated: u0,
            reputation-stake: u0,
            stake-locked-until: u0
        }
        (map-get? credit-profiles user)
    )))
)

(define-read-only (get-active-loan (borrower principal) (loan-id uint))
    (ok (map-get? active-loans {borrower: borrower, loan-id: loan-id}))
)

(define-read-only (get-max-borrowable (user principal))
    (let
        (
            (profile (default-to
                {
                    score: INITIAL_CREDIT_SCORE,
                    total-borrowed: u0,
                    total-repaid: u0,
                    loans-completed: u0,
                    defaults: u0,
                    last-updated: u0,
                    reputation-stake: u0,
                    stake-locked-until: u0
                }
                (map-get? credit-profiles user)
            ))
        )
        (ok (calculate-max-loan (get score profile) (get reputation-stake profile)))
    )
)

(define-read-only (get-interest-rate (user principal))
    (let
        (
            (profile (default-to
                {
                    score: INITIAL_CREDIT_SCORE,
                    total-borrowed: u0,
                    total-repaid: u0,
                    loans-completed: u0,
                    defaults: u0,
                    last-updated: u0,
                    reputation-stake: u0,
                    stake-locked-until: u0
                }
                (map-get? credit-profiles user)
            ))
        )
        (ok (calculate-interest-rate (get score profile)))
    )
)

(define-read-only (get-protocol-stats)
    (ok {
        total-loans: (var-get total-loans-issued),
        total-volume: (var-get total-volume),
        treasury: (var-get treasury-balance),
        total-liquidity: (var-get total-liquidity),
        active: (var-get protocol-active)
    })
)

(define-read-only (get-liquidity-provider (provider principal))
    (ok (map-get? liquidity-providers provider))
)

(define-read-only (is-loan-overdue (borrower principal) (loan-id uint))
    (match (map-get? active-loans {borrower: borrower, loan-id: loan-id})
        loan (ok (> stacks-block-height (+ (get due-block loan) GRACE_PERIOD_BLOCKS)))
        (ok false)
    )
)

;; ========================================
;; Public Functions - Credit Profile Management
;; ========================================

(define-public (initialize-profile)
    (let
        (
            (existing (map-get? credit-profiles tx-sender))
        )
        (asserts! (is-none existing) ERR_ALREADY_EXISTS)
        (ok (map-set credit-profiles tx-sender {
            score: INITIAL_CREDIT_SCORE,
            total-borrowed: u0,
            total-repaid: u0,
            loans-completed: u0,
            defaults: u0,
            last-updated: stacks-block-height,
            reputation-stake: u0,
            stake-locked-until: u0
        }))
    )
)

(define-public (stake-reputation (amount uint))
    (let
        (
            (profile (unwrap! (map-get? credit-profiles tx-sender) ERR_NOT_FOUND))
            (current-stake (get reputation-stake profile))
        )
        (asserts! (>= amount MIN_STAKE_AMOUNT) ERR_INVALID_AMOUNT)
        (asserts! (var-get protocol-active) ERR_UNAUTHORIZED)
        
        ;; Transfer STX to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        
        ;; Update profile with increased stake
        (ok (map-set credit-profiles tx-sender
            (merge profile {
                reputation-stake: (+ current-stake amount),
                stake-locked-until: (+ stacks-block-height STAKE_LOCK_PERIOD),
                last-updated: stacks-block-height
            })
        ))
    )
)

(define-public (unstake-reputation (amount uint))
    (let
        (
            (profile (unwrap! (map-get? credit-profiles tx-sender) ERR_NOT_FOUND))
            (current-stake (get reputation-stake profile))
            (locked-until (get stake-locked-until profile))
        )
        (asserts! (<= amount current-stake) ERR_INSUFFICIENT_BALANCE)
        (asserts! (>= stacks-block-height locked-until) ERR_STAKE_LOCKED)
        
        ;; Transfer STX back to user
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        
        ;; Update profile
        (ok (map-set credit-profiles tx-sender
            (merge profile {
                reputation-stake: (- current-stake amount),
                last-updated: stacks-block-height
            })
        ))
    )
)

;; ========================================
;; Public Functions - Lending Operations
;; ========================================

(define-public (request-loan (amount uint))
    (let
        (
            (profile (unwrap! (map-get? credit-profiles tx-sender) ERR_NOT_FOUND))
            (score (get score profile))
            (max-loan (calculate-max-loan score (get reputation-stake profile)))
            (interest-rate (calculate-interest-rate score))
            (total-due (calculate-total-due amount interest-rate))
            (loan-counter (default-to u0 (map-get? user-loan-counter tx-sender)))
            (new-loan-id (+ loan-counter u1))
            (protocol-fee (/ (* amount (var-get protocol-fee-bps)) u10000))
            (net-amount (- amount protocol-fee))
        )
        ;; Validations
        (asserts! (var-get protocol-active) ERR_UNAUTHORIZED)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (<= amount max-loan) ERR_INSUFFICIENT_SCORE)
        (asserts! (>= (var-get total-liquidity) amount) ERR_INSUFFICIENT_BALANCE)
        
        ;; Update liquidity pool
        (var-set total-liquidity (- (var-get total-liquidity) amount))
        
        ;; Add protocol fee to treasury
        (var-set treasury-balance (+ (var-get treasury-balance) protocol-fee))
        
        ;; Transfer net loan amount to borrower
        (try! (as-contract (stx-transfer? net-amount tx-sender tx-sender)))
        
        ;; Create loan record
        (map-set active-loans 
            {borrower: tx-sender, loan-id: new-loan-id}
            {
                amount: amount,
                interest-rate: interest-rate,
                due-block: (+ stacks-block-height (* BLOCKS_PER_DAY LOAN_TERM_DAYS)),
                total-due: total-due,
                paid-amount: u0,
                status: "active",
                created-at: stacks-block-height
            }
        )
        
        ;; Update counters
        (map-set user-loan-counter tx-sender new-loan-id)
        (var-set total-loans-issued (+ (var-get total-loans-issued) u1))
        (var-set total-volume (+ (var-get total-volume) amount))
        
        ;; Update profile
        (map-set credit-profiles tx-sender
            (merge profile {
                total-borrowed: (+ (get total-borrowed profile) amount),
                last-updated: stacks-block-height
            })
        )
        
        (ok new-loan-id)
    )
)

(define-public (repay-loan (loan-id uint) (amount uint))
    (let
        (
            (loan (unwrap! (map-get? active-loans {borrower: tx-sender, loan-id: loan-id}) ERR_NOT_FOUND))
            (profile (unwrap! (map-get? credit-profiles tx-sender) ERR_NOT_FOUND))
            (remaining (- (get total-due loan) (get paid-amount loan)))
            (payment (if (<= amount remaining) amount remaining))
            (new-paid (+ (get paid-amount loan) payment))
            (is-full-repayment (>= new-paid (get total-due loan)))
            (is-on-time (< stacks-block-height (get due-block loan)))
        )
        (asserts! (is-eq (get status loan) "active") ERR_LOAN_NOT_ACTIVE)
        (asserts! (> payment u0) ERR_INVALID_AMOUNT)
        
        ;; Transfer payment to contract
        (try! (stx-transfer? payment tx-sender (as-contract tx-sender)))
        
        ;; Return to liquidity pool
        (var-set total-liquidity (+ (var-get total-liquidity) payment))
        
        ;; Update loan status
        (map-set active-loans
            {borrower: tx-sender, loan-id: loan-id}
            (merge loan {
                paid-amount: new-paid,
                status: (if is-full-repayment "completed" "active")
            })
        )
        
        ;; Update profile and credit score if fully repaid
        (if is-full-repayment
            (let
                (
                    (score-adjustment (if is-on-time 20 5))
                    (new-score (adjust-credit-score (get score profile) score-adjustment))
                )
                (map-set credit-profiles tx-sender
                    (merge profile {
                        score: new-score,
                        total-repaid: (+ (get total-repaid profile) (get total-due loan)),
                        loans-completed: (+ (get loans-completed profile) u1),
                        last-updated: stacks-block-height
                    })
                )
            )
            (map-set credit-profiles tx-sender
                (merge profile {
                    total-repaid: (+ (get total-repaid profile) payment),
                    last-updated: stacks-block-height
                })
            )
        )
        
        (ok is-full-repayment)
    )
)

(define-public (mark-default (borrower principal) (loan-id uint))
    (let
        (
            (loan (unwrap! (map-get? active-loans {borrower: borrower, loan-id: loan-id}) ERR_NOT_FOUND))
            (profile (unwrap! (map-get? credit-profiles borrower) ERR_NOT_FOUND))
            (is-overdue (> stacks-block-height (+ (get due-block loan) GRACE_PERIOD_BLOCKS)))
        )
        (asserts! is-overdue ERR_PAYMENT_OVERDUE)
        (asserts! (is-eq (get status loan) "active") ERR_LOAN_NOT_ACTIVE)
        
        ;; Mark loan as defaulted
        (map-set active-loans
            {borrower: borrower, loan-id: loan-id}
            (merge loan {status: "defaulted"})
        )
        
        ;; Slash reputation stake if available
        (let
            (
                (stake (get reputation-stake profile))
                (slash-amount (if (> stake u0)
                    (/ (* stake u50) u100)  ;; Slash 50% of stake
                    u0
                ))
            )
            (if (> slash-amount u0)
                (var-set treasury-balance (+ (var-get treasury-balance) slash-amount))
                true
            )
            
            ;; Severely penalize credit score
            (let
                (
                    (new-score (adjust-credit-score (get score profile) -100))
                )
                (map-set credit-profiles borrower
                    (merge profile {
                        score: new-score,
                        defaults: (+ (get defaults profile) u1),
                        reputation-stake: (- stake slash-amount),
                        last-updated: stacks-block-height
                    })
                )
            )
        )
        
        (ok true)
    )
)

;; ========================================
;; Public Functions - Liquidity Pool
;; ========================================

(define-public (provide-liquidity (amount uint))
    (let
        (
            (existing (default-to
                {amount: u0, earnings: u0, joined-at: stacks-block-height}
                (map-get? liquidity-providers tx-sender)
            ))
        )
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (var-get protocol-active) ERR_UNAUTHORIZED)
        
        ;; Transfer STX to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        
        ;; Update provider record
        (map-set liquidity-providers tx-sender
            (merge existing {
                amount: (+ (get amount existing) amount)
            })
        )
        
        ;; Update total liquidity
        (var-set total-liquidity (+ (var-get total-liquidity) amount))
        
        (ok true)
    )
)

(define-public (withdraw-liquidity (amount uint))
    (let
        (
            (provider (unwrap! (map-get? liquidity-providers tx-sender) ERR_NOT_FOUND))
            (available (get amount provider))
        )
        (asserts! (<= amount available) ERR_INSUFFICIENT_BALANCE)
        (asserts! (>= (var-get total-liquidity) amount) ERR_INSUFFICIENT_BALANCE)
        
        ;; Transfer STX back to provider
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        
        ;; Update provider record
        (map-set liquidity-providers tx-sender
            (merge provider {
                amount: (- available amount)
            })
        )
        
        ;; Update total liquidity
        (var-set total-liquidity (- (var-get total-liquidity) amount))
        
        (ok true)
    )
)

;; ========================================
;; Admin Functions
;; ========================================

(define-public (set-protocol-active (active bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (ok (var-set protocol-active active))
    )
)

(define-public (set-protocol-fee (fee-bps uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (<= fee-bps u500) ERR_INVALID_PARAMETER) ;; Max 5%
        (ok (var-set protocol-fee-bps fee-bps))
    )
)

(define-public (withdraw-treasury (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (<= amount (var-get treasury-balance)) ERR_INSUFFICIENT_BALANCE)
        
        (try! (as-contract (stx-transfer? amount tx-sender recipient)))
        (var-set treasury-balance (- (var-get treasury-balance) amount))
        
        (ok true)
    )
)