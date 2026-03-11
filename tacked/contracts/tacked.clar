;; StackedCapital - Bitcoin-Backed Lending Protocol

;; =========================================
;; CONSTANTS
;; =========================================

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INSUFFICIENT-COLLATERAL (err u101))
(define-constant ERR-LOAN-NOT-FOUND (err u102))
(define-constant ERR-LOAN-ALREADY-EXISTS (err u103))
(define-constant ERR-ZERO-AMOUNT (err u104))
(define-constant ERR-REPAY-EXCEEDS-DEBT (err u105))
(define-constant ERR-NOT-LIQUIDATABLE (err u106))
(define-constant ERR-POOL-INSUFFICIENT-FUNDS (err u107))
(define-constant ERR-PAUSED (err u108))
(define-constant ERR-INVALID-PRICE (err u109))

(define-constant MIN-COLLATERAL-RATIO u15000)
(define-constant LIQUIDATION-THRESHOLD u12000)
(define-constant LIQUIDATION-BONUS u500)
(define-constant ANNUAL-INTEREST-RATE u800)
(define-constant BLOCKS-PER-YEAR u52560)
(define-constant PROTOCOL-FEE-RATE u50)
(define-constant BASIS-POINTS u10000)


;; =========================================
;; DATA VARS
;; =========================================

(define-data-var total-collateral-locked uint u0)
(define-data-var total-loans-issued uint u0)
(define-data-var total-interest-collected uint u0)
(define-data-var liquidity-pool-balance uint u0)
(define-data-var protocol-paused bool false)
(define-data-var stx-price-in-usd uint u2000)
(define-data-var price-oracle principal CONTRACT-OWNER)


;; =========================================
;; DATA MAPS
;; =========================================

(define-map collateral-deposits
  { owner: principal }
  {
    stx-amount: uint,
    deposited-at-block: uint,
    last-updated: uint
  }
)

(define-map loans
  { borrower: principal }
  {
    principal-amount: uint,
    interest-accrued: uint,
    opened-at-block: uint,
    last-interest-block: uint,
    is-active: bool
  }
)

(define-map protocol-fees
  { period: uint }
  { amount: uint }
)

(define-map liquidations
  { borrower: principal, block-height: uint }
  {
    collateral-seized: uint,
    debt-repaid: uint,
    liquidator: principal
  }
)


;; =========================================
;; READ-ONLY FUNCTIONS
;; =========================================

(define-read-only (get-collateral (owner principal))
  (map-get? collateral-deposits { owner: owner })
)

(define-read-only (get-loan (borrower principal))
  (map-get? loans { borrower: borrower })
)

(define-read-only (get-stx-price)
  (var-get stx-price-in-usd)
)

(define-read-only (get-protocol-stats)
  {
    total-collateral-locked: (var-get total-collateral-locked),
    total-loans-issued: (var-get total-loans-issued),
    total-interest-collected: (var-get total-interest-collected),
    liquidity-pool-balance: (var-get liquidity-pool-balance),
    is-paused: (var-get protocol-paused)
  }
)

(define-read-only (calculate-interest (borrower principal))
  (match (map-get? loans { borrower: borrower })
    loan
    (let
      (
        (blocks-elapsed (- block-height (get last-interest-block loan)))
        (principal (get principal-amount loan))
        (interest (/ (* (* principal ANNUAL-INTEREST-RATE) blocks-elapsed) (* BLOCKS-PER-YEAR BASIS-POINTS)))
      )
      (ok (+ (get interest-accrued loan) interest))
    )
    (err ERR-LOAN-NOT-FOUND)
  )
)

(define-read-only (get-collateral-ratio (borrower principal))
  (match (map-get? collateral-deposits { owner: borrower })
    deposit
    (match (map-get? loans { borrower: borrower })
      loan
      (let
        (
          (collateral-value (* (get stx-amount deposit) (var-get stx-price-in-usd)))
          (total-debt (+ (get principal-amount loan) (get interest-accrued loan)))
        )
        (if (> total-debt u0)
          (ok (/ (* collateral-value BASIS-POINTS) total-debt))
          (ok u999999)
        )
      )
      (err ERR-LOAN-NOT-FOUND)
    )
    (err ERR-INSUFFICIENT-COLLATERAL)
  )
)

(define-read-only (is-liquidatable (borrower principal))
  (match (get-collateral-ratio borrower)
    ratio (ok (< ratio LIQUIDATION-THRESHOLD))
    err (ok false)
  )
)

(define-read-only (get-max-borrow-amount (collateral-amount uint))
  (let
    (
      (collateral-value (* collateral-amount (var-get stx-price-in-usd)))
      (max-borrow (/ (* collateral-value BASIS-POINTS) MIN-COLLATERAL-RATIO))
    )
    max-borrow
  )
)


;; =========================================
;; PRIVATE HELPERS
;; =========================================

(define-private (is-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-active)
  (not (var-get protocol-paused))
)

(define-private (update-interest (borrower principal))
  (match (map-get? loans { borrower: borrower })
    loan
    (let
      (
        (blocks-elapsed (- block-height (get last-interest-block loan)))
        (principal (get principal-amount loan))
        (new-interest (/ (* (* principal ANNUAL-INTEREST-RATE) blocks-elapsed) (* BLOCKS-PER-YEAR BASIS-POINTS)))
        (total-interest (+ (get interest-accrued loan) new-interest))
      )
      (map-set loans
        { borrower: borrower }
        (merge loan {
          interest-accrued: total-interest,
          last-interest-block: block-height
        })
      )
      (ok total-interest)
    )
    (err ERR-LOAN-NOT-FOUND)
  )
)


;; =========================================
;; PUBLIC FUNCTIONS
;; =========================================

(define-public (deposit-collateral (amount uint))
  (begin
    (asserts! (is-active) ERR-PAUSED)
    (asserts! (> amount u0) ERR-ZERO-AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (match (map-get? collateral-deposits { owner: tx-sender })
      existing-deposit
      (map-set collateral-deposits
        { owner: tx-sender }
        (merge existing-deposit {
          stx-amount: (+ (get stx-amount existing-deposit) amount),
          last-updated: block-height
        })
      )
      (map-set collateral-deposits
        { owner: tx-sender }
        {
          stx-amount: amount,
          deposited-at-block: block-height,
          last-updated: block-height
        }
      )
    )
    (var-set total-collateral-locked (+ (var-get total-collateral-locked) amount))
    (print { event: "collateral-deposited", user: tx-sender, amount: amount, block: block-height })
    (ok amount)
  )
)

(define-public (withdraw-collateral (amount uint))
  (begin
    (asserts! (is-active) ERR-PAUSED)
    (asserts! (> amount u0) ERR-ZERO-AMOUNT)
    (match (map-get? collateral-deposits { owner: tx-sender })
      deposit
      (begin
        (asserts! (>= (get stx-amount deposit) amount) ERR-INSUFFICIENT-COLLATERAL)
        (match (map-get? loans { borrower: tx-sender })
          loan
          (if (get is-active loan)
            (let
              (
                (remaining-collateral (- (get stx-amount deposit) amount))
                (max-borrow (get-max-borrow-amount remaining-collateral))
                (total-debt (+ (get principal-amount loan) (get interest-accrued loan)))
              )
              (asserts! (>= max-borrow total-debt) ERR-INSUFFICIENT-COLLATERAL)
            )
            true
          )
          true
        )
        (map-set collateral-deposits
          { owner: tx-sender }
          (merge deposit { stx-amount: (- (get stx-amount deposit) amount), last-updated: block-height })
        )
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        (var-set total-collateral-locked (- (var-get total-collateral-locked) amount))
        (print { event: "collateral-withdrawn", user: tx-sender, amount: amount, block: block-height })
        (ok amount)
      )
      ERR-INSUFFICIENT-COLLATERAL
    )
  )
)

(define-public (borrow (amount uint))
  (begin
    (asserts! (is-active) ERR-PAUSED)
    (asserts! (> amount u0) ERR-ZERO-AMOUNT)
    (match (map-get? collateral-deposits { owner: tx-sender })
      deposit
      (begin
        (match (map-get? loans { borrower: tx-sender })
          existing-loan
          (asserts! (not (get is-active existing-loan)) ERR-LOAN-ALREADY-EXISTS)
          true
        )
        (asserts! (>= (var-get liquidity-pool-balance) amount) ERR-POOL-INSUFFICIENT-FUNDS)
        (let
          (
            (max-borrow (get-max-borrow-amount (get stx-amount deposit)))
            (protocol-fee (/ (* amount PROTOCOL-FEE-RATE) BASIS-POINTS))
            (amount-after-fee (- amount protocol-fee))
          )
          (asserts! (<= amount max-borrow) ERR-INSUFFICIENT-COLLATERAL)
          (map-set loans
            { borrower: tx-sender }
            {
              principal-amount: amount,
              interest-accrued: u0,
              opened-at-block: block-height,
              last-interest-block: block-height,
              is-active: true
            }
          )
          (var-set liquidity-pool-balance (- (var-get liquidity-pool-balance) amount))
          (var-set total-loans-issued (+ (var-get total-loans-issued) amount))
          (try! (as-contract (stx-transfer? amount-after-fee tx-sender tx-sender)))
          (print { event: "loan-opened", borrower: tx-sender, amount: amount, fee: protocol-fee, block: block-height })
          (ok amount-after-fee)
        )
      )
      ERR-INSUFFICIENT-COLLATERAL
    )
  )
)

(define-public (repay (amount uint))
  (begin
    (asserts! (is-active) ERR-PAUSED)
    (asserts! (> amount u0) ERR-ZERO-AMOUNT)
    (let ((loan (unwrap! (map-get? loans { borrower: tx-sender }) ERR-LOAN-NOT-FOUND)))
      (asserts! (get is-active loan) ERR-LOAN-NOT-FOUND)
      (let
        (
          (blocks-elapsed (- block-height (get last-interest-block loan)))
          (principal (get principal-amount loan))
        )
        (let ((new-interest (/ (* (* principal ANNUAL-INTEREST-RATE) blocks-elapsed) (* BLOCKS-PER-YEAR BASIS-POINTS))))
          (let ((total-interest (+ (get interest-accrued loan) new-interest)))
            (map-set loans
              { borrower: tx-sender }
              (merge loan {
                interest-accrued: total-interest,
                last-interest-block: block-height
              })
            )
            (let ((updated-loan (unwrap! (map-get? loans { borrower: tx-sender }) ERR-LOAN-NOT-FOUND)))
              (let ((total-debt (+ (get principal-amount updated-loan) (get interest-accrued updated-loan))))
                (asserts! (<= amount total-debt) ERR-REPAY-EXCEEDS-DEBT)
                (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
                (var-set liquidity-pool-balance (+ (var-get liquidity-pool-balance) amount))
                (if (is-eq amount total-debt)
                  (begin
                    (map-set loans
                      { borrower: tx-sender }
                      (merge updated-loan { is-active: false, principal-amount: u0, interest-accrued: u0 })
                    )
                    (var-set total-interest-collected (+ (var-get total-interest-collected) (get interest-accrued updated-loan)))
                    (print { event: "loan-closed", borrower: tx-sender, total-repaid: amount, block: block-height })
                    true
                  )
                  (begin
                    (let ((interest (get interest-accrued updated-loan)))
                      (let
                        (
                          (interest-paid (if (>= amount interest) interest amount))
                          (principal-paid (if (> amount interest) (- amount interest) u0))
                        )
                        (map-set loans
                          { borrower: tx-sender }
                          (merge updated-loan {
                            principal-amount: (- (get principal-amount updated-loan) principal-paid),
                            interest-accrued: (- interest interest-paid)
                          })
                        )
                        (var-set total-interest-collected (+ (var-get total-interest-collected) interest-paid))
                        (print { event: "loan-partially-repaid", borrower: tx-sender, amount-paid: amount, remaining-debt: (- total-debt amount), block: block-height })
                        true
                      )
                    )
                  )
                )
                (ok amount)
              )
            )
          )
        )
      )
    )
  )
)