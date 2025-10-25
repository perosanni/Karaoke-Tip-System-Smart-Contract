;; Karaoke Tip System Smart Contract
;; A decentralized tipping platform for karaoke performers

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-performer-inactive (err u106))
(define-constant err-self-tip (err u107))
(define-constant err-invalid-percentage (err u108))

;; Minimum tip amount (0.1 STX)
(define-constant min-tip-amount u100000)

;; Platform fee percentage (5%)
(define-data-var platform-fee-percentage uint u5)

;; Data Variables
(define-data-var total-tips-processed uint u0)
(define-data-var platform-earnings uint u0)

;; Data Maps
(define-map performers 
  principal 
  {
    name: (string-ascii 50),
    total-tips-received: uint,
    tip-count: uint,
    active: bool,
    registered-at: uint
  }
)

(define-map performer-ratings
  principal
  {
    total-rating: uint,
    rating-count: uint,
    average-rating: uint
  }
)

(define-map tips
  uint
  {
    tipper: principal,
    performer: principal,
    amount: uint,
    message: (optional (string-utf8 200)),
    timestamp: uint,
    rating: uint
  }
)

(define-map tipper-history
  {tipper: principal, index: uint}
  uint
)

(define-map performer-tip-history
  {performer: principal, index: uint}
  uint
)

(define-map withdrawable-balance
  principal
  uint
)

;; Read-only functions
(define-read-only (get-performer (performer principal))
  (map-get? performers performer)
)

(define-read-only (get-performer-rating (performer principal))
  (map-get? performer-ratings performer)
)

(define-read-only (get-tip (tip-id uint))
  (map-get? tips tip-id)
)

(define-read-only (get-withdrawable-balance (performer principal))
  (default-to u0 (map-get? withdrawable-balance performer))
)

(define-read-only (get-platform-stats)
  (ok {
    total-tips: (var-get total-tips-processed),
    platform-earnings: (var-get platform-earnings),
    platform-fee: (var-get platform-fee-percentage)
  })
)

(define-read-only (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u100)
)

(define-read-only (get-tipper-tip-id (tipper principal) (index uint))
  (map-get? tipper-history {tipper: tipper, index: index})
)

(define-read-only (get-performer-tip-id (performer principal) (index uint))
  (map-get? performer-tip-history {performer: performer, index: index})
)

(define-read-only (is-performer-active (performer principal))
  (match (map-get? performers performer)
    performer-data (ok (get active performer-data))
    (ok false)
  )
)

;; Public functions
(define-public (register-performer (name (string-ascii 50)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? performers caller)) err-already-exists)
    (asserts! (> (len name) u0) err-invalid-amount)
    (ok (map-set performers caller {
      name: name,
      total-tips-received: u0,
      tip-count: u0,
      active: true,
      registered-at: block-height
    }))
  )
)

(define-public (update-performer-status (active bool))
  (let
    (
      (caller tx-sender)
      (performer-data (unwrap! (map-get? performers caller) err-not-found))
    )
    (ok (map-set performers caller 
      (merge performer-data {active: active})
    ))
  )
)

(define-public (send-tip (performer principal) (amount uint) (rating uint) (message (optional (string-utf8 200))))
  (let
    (
      (tipper tx-sender)
      (tip-id (var-get total-tips-processed))
      (performer-data (unwrap! (map-get? performers performer) err-not-found))
      (platform-fee (calculate-platform-fee amount))
      (performer-amount (- amount platform-fee))
      (current-balance (get-withdrawable-balance performer))
      (tipper-data (map-get? performers tipper))
      (tipper-tip-count (match tipper-data
        data (get tip-count data)
        u0))
    )
    ;; Validations
    (asserts! (not (is-eq tipper performer)) err-self-tip)
    (asserts! (get active performer-data) err-performer-inactive)
    (asserts! (>= amount min-tip-amount) err-invalid-amount)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-percentage)
    
    ;; Transfer STX
    (try! (stx-transfer? amount tipper (as-contract tx-sender)))
    
    ;; Record tip
    (map-set tips tip-id {
      tipper: tipper,
      performer: performer,
      amount: amount,
      message: message,
      timestamp: block-height,
      rating: rating
    })
    
    ;; Update tipper history
    (map-set tipper-history {tipper: tipper, index: tipper-tip-count} tip-id)
    
    ;; Update performer history
    (map-set performer-tip-history 
      {performer: performer, index: (get tip-count performer-data)} 
      tip-id
    )
    
    ;; Update performer data
    (map-set performers performer 
      (merge performer-data {
        total-tips-received: (+ (get total-tips-received performer-data) amount),
        tip-count: (+ (get tip-count performer-data) u1)
      })
    )
    
    ;; Update withdrawable balance
    (map-set withdrawable-balance performer (+ current-balance performer-amount))
    
    ;; Update platform earnings
    (var-set platform-earnings (+ (var-get platform-earnings) platform-fee))
    
    ;; Update rating
    (update-rating performer rating)
    
    ;; Increment tip counter
    (var-set total-tips-processed (+ tip-id u1))
    
    (ok tip-id)
  )
)

(define-private (update-rating (performer principal) (new-rating uint))
  (let
    (
      (current-ratings (default-to 
        {total-rating: u0, rating-count: u0, average-rating: u0}
        (map-get? performer-ratings performer)))
      (updated-total (+ (get total-rating current-ratings) new-rating))
      (updated-count (+ (get rating-count current-ratings) u1))
      (new-average (/ updated-total updated-count))
    )
    (map-set performer-ratings performer {
      total-rating: updated-total,
      rating-count: updated-count,
      average-rating: new-average
    })
  )
)

(define-public (withdraw-tips)
  (let
    (
      (performer tx-sender)
      (balance (get-withdrawable-balance performer))
    )
    (asserts! (> balance u0) err-insufficient-balance)
    (asserts! (is-some (map-get? performers performer)) err-not-found)
    
    ;; Reset balance
    (map-set withdrawable-balance performer u0)
    
    ;; Transfer STX from contract to performer
    (try! (as-contract (stx-transfer? balance tx-sender performer)))
    
    (ok balance)
  )
)

(define-public (withdraw-platform-earnings)
  (let
    (
      (earnings (var-get platform-earnings))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> earnings u0) err-insufficient-balance)
    
    ;; Reset earnings
    (var-set platform-earnings u0)
    
    ;; Transfer to owner
    (try! (as-contract (stx-transfer? earnings tx-sender contract-owner)))
    
    (ok earnings)
  )
)

(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u20) err-invalid-percentage)
    (ok (var-set platform-fee-percentage new-fee))
  )
)

;; Batch tip function for multiple performers
(define-public (send-batch-tips 
  (performers-list (list 10 principal)) 
  (amounts-list (list 10 uint))
  (ratings-list (list 10 uint)))
  (let
    (
      (results (map batch-tip-helper performers-list amounts-list ratings-list))
    )
    (ok results)
  )
)

(define-private (batch-tip-helper (performer principal) (amount uint) (rating uint))
  (match (send-tip performer amount rating none)
    success true
    error false
  )
)

;; Get performer leaderboard data
(define-read-only (get-performer-stats (performer principal))
  (let
    (
      (performer-data (map-get? performers performer))
      (rating-data (map-get? performer-ratings performer))
    )
    (ok {
      performer-info: performer-data,
      ratings: rating-data,
      withdrawable: (get-withdrawable-balance performer)
    })
  )
)