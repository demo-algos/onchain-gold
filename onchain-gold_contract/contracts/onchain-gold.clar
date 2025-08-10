
;; title: Onchain Gold - Synthetic Gold Token
;; version: 1.0.0
;; summary: A synthetic asset providing exposure to gold without physical storage
;; description: This contract implements a synthetic gold token (sGOLD) backed by STX collateral
;;              Users can mint sGOLD tokens by depositing STX as collateral, with prices determined by oracle feeds

;; traits
;; SIP-010 compliant functions defined below

;; token definitions
(define-fungible-token synthetic-gold)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-collateral (err u104))
(define-constant err-oracle-not-set (err u105))
(define-constant err-liquidation-threshold-reached (err u106))
(define-constant err-invalid-price (err u107))

;; Minimum collateral ratio (150% = 15000 basis points)
(define-constant min-collateral-ratio u15000)
;; Liquidation threshold (120% = 12000 basis points)
(define-constant liquidation-threshold u12000)
;; Basis points denominator (100% = 10000)
(define-constant basis-points u10000)

;; data vars
(define-data-var gold-price-usd uint u200000) ;; Gold price in cents ($2000.00)
(define-data-var stx-price-usd uint u100) ;; STX price in cents ($1.00)
(define-data-var oracle-address (optional principal) none)
(define-data-var total-collateral uint u0)
(define-data-var contract-paused bool false)

;; data maps
(define-map user-collateral principal uint)
(define-map user-debt principal uint)

;; SIP-010 Standard Functions

(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
    (begin
        (asserts! (or (is-eq tx-sender sender) (is-eq contract-caller sender)) err-not-token-owner)
        (ft-transfer? synthetic-gold amount sender recipient)
    )
)

(define-read-only (get-name)
    (ok "Synthetic Gold")
)

(define-read-only (get-symbol)
    (ok "sGOLD")
)

(define-read-only (get-decimals)
    (ok u6)
)

(define-read-only (get-balance (who principal))
    (ok (ft-get-balance synthetic-gold who))
)

(define-read-only (get-total-supply)
    (ok (ft-get-supply synthetic-gold))
)

(define-read-only (get-token-uri)
    (ok none)
)

;; Oracle Functions

(define-public (set-oracle (new-oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set oracle-address (some new-oracle)))
    )
)

(define-public (update-gold-price (new-price uint))
    (begin
        (asserts! (is-some (var-get oracle-address)) err-oracle-not-set)
        (asserts! (is-eq tx-sender (unwrap-panic (var-get oracle-address))) err-owner-only)
        (asserts! (> new-price u0) err-invalid-price)
        (ok (var-set gold-price-usd new-price))
    )
)

(define-public (update-stx-price (new-price uint))
    (begin
        (asserts! (is-some (var-get oracle-address)) err-oracle-not-set)
        (asserts! (is-eq tx-sender (unwrap-panic (var-get oracle-address))) err-owner-only)
        (asserts! (> new-price u0) err-invalid-price)
        (ok (var-set stx-price-usd new-price))
    )
)

;; Core Functionality

(define-public (mint-sgold (stx-amount uint))
    (let (
        (user tx-sender)
        (current-collateral (default-to u0 (map-get? user-collateral user)))
        (current-debt (default-to u0 (map-get? user-debt user)))
        (stx-value-usd (/ (* stx-amount (var-get stx-price-usd)) u1000000)) ;; Convert microSTX to USD cents
        (max-mintable (/ (* stx-value-usd basis-points) min-collateral-ratio))
        (gold-price (var-get gold-price-usd))
        (sgold-amount (/ (* max-mintable u1000000) gold-price)) ;; Convert to micro-sGOLD
    )
        (asserts! (not (var-get contract-paused)) err-owner-only)
        (asserts! (> stx-amount u0) err-invalid-amount)
        
        ;; Transfer STX collateral to contract
        (try! (stx-transfer? stx-amount user (as-contract tx-sender)))
        
        ;; Update user's collateral and debt
        (map-set user-collateral user (+ current-collateral stx-amount))
        (map-set user-debt user (+ current-debt sgold-amount))
        (var-set total-collateral (+ (var-get total-collateral) stx-amount))
        
        ;; Mint sGOLD tokens
        (ft-mint? synthetic-gold sgold-amount user)
    )
)

(define-public (burn-sgold (sgold-amount uint))
    (let (
        (user tx-sender)
        (current-collateral (default-to u0 (map-get? user-collateral user)))
        (current-debt (default-to u0 (map-get? user-debt user)))
        (gold-price (var-get gold-price-usd))
        (stx-price (var-get stx-price-usd))
        (debt-value-usd (/ (* current-debt gold-price) u1000000)) ;; Convert micro-sGOLD to USD cents
        (burn-value-usd (/ (* sgold-amount gold-price) u1000000))
        (remaining-debt-value (- debt-value-usd burn-value-usd))
        (required-collateral-value (* remaining-debt-value min-collateral-ratio))
        (required-collateral-stx (/ (* required-collateral-value u1000000) stx-price))
        (excess-collateral (if (> current-collateral required-collateral-stx)
                             (- current-collateral required-collateral-stx)
                             u0))
    )
        (asserts! (not (var-get contract-paused)) err-owner-only)
        (asserts! (> sgold-amount u0) err-invalid-amount)
        (asserts! (<= sgold-amount current-debt) err-insufficient-balance)
        
        ;; Burn sGOLD tokens
        (try! (ft-burn? synthetic-gold sgold-amount user))
        
        ;; Update debt
        (map-set user-debt user (- current-debt sgold-amount))
        
        ;; Return excess collateral if any
        (if (> excess-collateral u0)
            (begin
                (try! (as-contract (stx-transfer? excess-collateral tx-sender user)))
                (map-set user-collateral user required-collateral-stx)
                (var-set total-collateral (- (var-get total-collateral) excess-collateral))
                (ok excess-collateral)
            )
            (ok u0)
        )
    )
)

(define-public (liquidate-position (user principal))
    (let (
        (user-collateral-amount (default-to u0 (map-get? user-collateral user)))
        (user-debt-amount (default-to u0 (map-get? user-debt user)))
        (collateral-ratio (get-collateral-ratio user))
    )
        (asserts! (not (var-get contract-paused)) err-owner-only)
        (asserts! (< collateral-ratio liquidation-threshold) err-liquidation-threshold-reached)
        
        ;; Transfer collateral to liquidator
        (try! (as-contract (stx-transfer? user-collateral-amount tx-sender tx-sender)))
        
        ;; Clear user's position
        (map-delete user-collateral user)
        (map-delete user-debt user)
        (var-set total-collateral (- (var-get total-collateral) user-collateral-amount))
        
        ;; Burn debt tokens from liquidator
        (ft-burn? synthetic-gold user-debt-amount tx-sender)
    )
)

;; Admin Functions

(define-public (pause-contract)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set contract-paused true))
    )
)

(define-public (unpause-contract)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set contract-paused false))
    )
)

;; Read-Only Functions

(define-read-only (get-collateral-ratio (user principal))
    (let (
        (user-collateral-amount (default-to u0 (map-get? user-collateral user)))
        (user-debt-amount (default-to u0 (map-get? user-debt user)))
        (stx-price (var-get stx-price-usd))
        (gold-price (var-get gold-price-usd))
        (collateral-value-usd (/ (* user-collateral-amount stx-price) u1000000))
        (debt-value-usd (/ (* user-debt-amount gold-price) u1000000))
    )
        (if (is-eq debt-value-usd u0)
            u0
            (/ (* collateral-value-usd basis-points) debt-value-usd)
        )
    )
)

(define-read-only (get-user-position (user principal))
    (ok {
        collateral: (default-to u0 (map-get? user-collateral user)),
        debt: (default-to u0 (map-get? user-debt user)),
        collateral-ratio: (get-collateral-ratio user)
    })
)

(define-read-only (get-gold-price)
    (var-get gold-price-usd)
)

(define-read-only (get-stx-price)
    (var-get stx-price-usd)
)

(define-read-only (get-total-collateral)
    (var-get total-collateral)
)

(define-read-only (is-contract-paused)
    (var-get contract-paused)
)

(define-read-only (get-max-mintable (stx-amount uint))
    (let (
        (stx-value-usd (/ (* stx-amount (var-get stx-price-usd)) u1000000))
        (max-mintable-usd (/ (* stx-value-usd basis-points) min-collateral-ratio))
        (gold-price (var-get gold-price-usd))
    )
        (/ (* max-mintable-usd u1000000) gold-price)
    )
)

;; private functions
(define-private (is-owner)
    (is-eq tx-sender contract-owner)
)
