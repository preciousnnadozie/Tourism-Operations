;; Tourism Analytics and Management Platform Smart Contract
;; This smart contract provides a comprehensive blockchain-based solution for tourism businesses
;; to manage visitor experiences, track real-time capacity metrics, collect guest feedback,
;; administer loyalty reward programs, and generate detailed analytics for business intelligence.
;; Features include destination registration, visit logging, occupancy tracking, rating systems,
;; automated loyalty points, daily and monthly analytics aggregation, and emergency controls.

;; Access control and validation error codes
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INVALID-DESTINATION-DATA (err u101))
(define-constant ERR-INVALID-VISITOR-DATA (err u102))
(define-constant ERR-RATING-OUT-OF-RANGE (err u103))
(define-constant ERR-DUPLICATE-ENTRY (err u104))
(define-constant ERR-NOT-FOUND (err u105))
(define-constant ERR-INVALID-NUMBER (err u106))
(define-constant ERR-CAPACITY-EXCEEDED (err u107))

;; System configuration parameters
(define-constant contract-owner tx-sender)
(define-constant max-destinations u100)
(define-constant max-entry-fee u1000000)
(define-constant max-visit-duration u86400)
(define-constant loyalty-points-premium u10)
(define-constant loyalty-points-standard u5)
(define-constant blocks-per-day u144)
(define-constant min-rating-for-premium u3)

;; Global state tracking for platform metrics
(define-data-var total-visitors uint u0)
(define-data-var total-destinations uint u0)
(define-data-var total-revenue uint u0)
(define-data-var active-destinations (list 100 uint) (list))
(define-data-var next-destination-id uint u1)
(define-data-var next-visit-id uint u1)

;; Core destination data with comprehensive performance metrics
(define-map destinations
  { destination-id: uint }
  {
    name: (string-ascii 100),
    category: (string-ascii 50),
    location: (string-ascii 100),
    entry-fee: uint,
    max-capacity: uint,
    current-occupancy: uint,
    total-visits: uint,
    total-revenue: uint,
    avg-rating: uint,
    rating-count: uint,
    is-active: bool,
    created-at: uint
  }
)

;; Visitor profile tracking with spending and preference analytics
(define-map visitor-profiles
  { visitor-address: principal }
  {
    visit-count: uint,
    total-spent: uint,
    favorite-categories: (list 5 (string-ascii 50)),
    last-visit: uint,
    loyalty-points: uint,
    is-verified: bool
  }
)

;; Individual visit records with ratings and reviews
(define-map visit-records
  { visit-id: uint }
  {
    visitor: principal,
    destination-id: uint,
    check-in: uint,
    duration: uint,
    amount-paid: uint,
    rating: uint,
    review: (optional (string-ascii 500))
  }
)

;; Daily analytics aggregation per destination
(define-map daily-analytics
  { day-id: uint, destination-id: uint }
  {
    visitor-count: uint,
    revenue: uint,
    avg-duration: uint,
    avg-rating: uint
  }
)

;; Monthly reporting aggregation per destination
(define-map monthly-reports
  { year: uint, month: uint, destination-id: uint }
  {
    total-visitors: uint,
    total-revenue: uint,
    avg-rating: uint,
    peak-day: uint
  }
)

;; Validates string length for names and locations
(define-private (valid-long-string (text (string-ascii 100)))
  (and (> (len text) u0) (<= (len text) u100))
)

;; Validates string length for category fields
(define-private (valid-category-string (text (string-ascii 50)))
  (and (> (len text) u0) (<= (len text) u50))
)

;; Validates string length for review content
(define-private (valid-review-string (text (string-ascii 500)))
  (and (> (len text) u0) (<= (len text) u500))
)

;; Computes average with zero-division protection
(define-private (safe-average (sum uint) (count uint))
  (if (is-eq count u0)
    u0
    (/ sum count)
  )
)

;; Converts block height to day identifier for analytics
(define-private (height-to-day (current-height uint))
  (/ current-height blocks-per-day)
)

;; Appends destination to active tracking list
(define-private (append-active-destination (destination-id uint))
  (let ((current-list (var-get active-destinations)))
    (match (as-max-len? (append current-list destination-id) u100)
      new-list (begin (var-set active-destinations new-list) true)
      false
    )
  )
)

;; Deactivates a destination in fold operation
(define-private (deactivate-single (destination-id uint) (status bool))
  (begin
    (match (map-get? destinations { destination-id: destination-id })
      dest-data
      (map-set destinations
        { destination-id: destination-id }
        (merge dest-data { is-active: false })
      )
      false
    )
    status
  )
)

;; Reactivates a destination in fold operation
(define-private (reactivate-single (destination-id uint) (status bool))
  (begin
    (match (map-get? destinations { destination-id: destination-id })
      dest-data
      (map-set destinations
        { destination-id: destination-id }
        (merge dest-data { is-active: true })
      )
      false
    )
    status
  )
)

;; Creates a new tourism destination with full validation
(define-public (create-destination 
  (name (string-ascii 100))
  (category (string-ascii 50))
  (location (string-ascii 100))
  (entry-fee uint)
  (max-capacity uint))
  (let ((destination-id (var-get next-destination-id)))
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (valid-long-string name) ERR-INVALID-DESTINATION-DATA)
    (asserts! (valid-category-string category) ERR-INVALID-DESTINATION-DATA)
    (asserts! (valid-long-string location) ERR-INVALID-DESTINATION-DATA)
    (asserts! (> max-capacity u0) ERR-INVALID-NUMBER)
    (asserts! (<= entry-fee max-entry-fee) ERR-INVALID-NUMBER)
    (map-set destinations
      { destination-id: destination-id }
      {
        name: name,
        category: category,
        location: location,
        entry-fee: entry-fee,
        max-capacity: max-capacity,
        current-occupancy: u0,
        total-visits: u0,
        total-revenue: u0,
        avg-rating: u0,
        rating-count: u0,
        is-active: true,
        created-at: burn-block-height
      }
    )
    (var-set next-destination-id (+ destination-id u1))
    (var-set total-destinations (+ (var-get total-destinations) u1))
    (append-active-destination destination-id)
    (ok destination-id)
  )
)

;; Records a visitor experience with automated analytics updates
(define-public (record-visit 
  (destination-id uint)
  (duration uint)
  (rating uint)
  (review (optional (string-ascii 500))))
  (let (
    (visit-id (var-get next-visit-id))
    (current-block-height burn-block-height)
    (day-id (height-to-day current-block-height))
    (dest-data (unwrap! (map-get? destinations { destination-id: destination-id }) ERR-INVALID-DESTINATION-DATA))
    (visitor-data (default-to 
      { visit-count: u0, total-spent: u0, favorite-categories: (list), last-visit: u0, loyalty-points: u0, is-verified: false }
      (map-get? visitor-profiles { visitor-address: tx-sender })
    ))
    (payment (get entry-fee dest-data))
  )
    (asserts! (get is-active dest-data) ERR-INVALID-DESTINATION-DATA)
    (asserts! (<= rating u5) ERR-RATING-OUT-OF-RANGE)
    (asserts! (> rating u0) ERR-RATING-OUT-OF-RANGE)
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (asserts! (<= duration max-visit-duration) ERR-INVALID-NUMBER)
    (asserts! (< (get current-occupancy dest-data) (get max-capacity dest-data)) ERR-CAPACITY-EXCEEDED)
    (asserts! (match review
      review-text (valid-review-string review-text)
      true
    ) ERR-INVALID-DESTINATION-DATA)
    (map-set visit-records
      { visit-id: visit-id }
      {
        visitor: tx-sender,
        destination-id: destination-id,
        check-in: current-block-height,
        duration: duration,
        amount-paid: payment,
        rating: rating,
        review: review
      }
    )
    (map-set destinations
      { destination-id: destination-id }
      (merge dest-data {
        current-occupancy: (+ (get current-occupancy dest-data) u1),
        total-visits: (+ (get total-visits dest-data) u1),
        total-revenue: (+ (get total-revenue dest-data) payment),
        avg-rating: (safe-average 
          (+ (* (get avg-rating dest-data) (get rating-count dest-data)) rating)
          (+ (get rating-count dest-data) u1)
        ),
        rating-count: (+ (get rating-count dest-data) u1)
      })
    )
    (map-set visitor-profiles
      { visitor-address: tx-sender }
      (merge visitor-data {
        visit-count: (+ (get visit-count visitor-data) u1),
        total-spent: (+ (get total-spent visitor-data) payment),
        last-visit: current-block-height,
        loyalty-points: (+ (get loyalty-points visitor-data) 
          (if (> rating min-rating-for-premium) loyalty-points-premium loyalty-points-standard))
      })
    )
    (let ((daily-data (default-to 
      { visitor-count: u0, revenue: u0, avg-duration: u0, avg-rating: u0 }
      (map-get? daily-analytics { day-id: day-id, destination-id: destination-id })
    )))
      (map-set daily-analytics
        { day-id: day-id, destination-id: destination-id }
        {
          visitor-count: (+ (get visitor-count daily-data) u1),
          revenue: (+ (get revenue daily-data) payment),
          avg-duration: (safe-average 
            (+ (* (get avg-duration daily-data) (get visitor-count daily-data)) duration)
            (+ (get visitor-count daily-data) u1)
          ),
          avg-rating: (safe-average 
            (+ (* (get avg-rating daily-data) (get visitor-count daily-data)) rating)
            (+ (get visitor-count daily-data) u1)
          )
        }
      )
    )
    (var-set next-visit-id (+ visit-id u1))
    (var-set total-visitors (+ (var-get total-visitors) u1))
    (var-set total-revenue (+ (var-get total-revenue) payment))
    (ok visit-id)
  )
)

;; Processes visitor departure and updates occupancy
(define-public (checkout-visitor (destination-id uint))
  (let ((dest-data (unwrap! (map-get? destinations { destination-id: destination-id }) ERR-INVALID-DESTINATION-DATA)))
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (asserts! (> (get current-occupancy dest-data) u0) ERR-NOT-FOUND)
    (map-set destinations
      { destination-id: destination-id }
      (merge dest-data {
        current-occupancy: (- (get current-occupancy dest-data) u1)
      })
    )
    (ok true)
  )
)

;; Updates the operational status of a destination
(define-public (set-destination-status (destination-id uint) (is-active bool))
  (let ((dest-data (unwrap! (map-get? destinations { destination-id: destination-id }) ERR-INVALID-DESTINATION-DATA)))
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (map-set destinations
      { destination-id: destination-id }
      (merge dest-data { is-active: is-active })
    )
    (ok true)
  )
)

;; Verifies a visitor account for special privileges
(define-public (verify-visitor (visitor-address principal))
  (let ((visitor-data (unwrap! (map-get? visitor-profiles { visitor-address: visitor-address }) ERR-INVALID-VISITOR-DATA)))
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (not (is-eq visitor-address contract-owner)) ERR-INVALID-VISITOR-DATA)
    (map-set visitor-profiles
      { visitor-address: visitor-address }
      (merge visitor-data { is-verified: true })
    )
    (ok true)
  )
)

;; Emergency function to deactivate all destinations
(define-public (shutdown-all-destinations)
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (fold deactivate-single (var-get active-destinations) true)
    (ok true)
  )
)

;; Emergency function to reactivate all destinations
(define-public (reactivate-all-destinations)
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (fold reactivate-single (var-get active-destinations) true)
    (ok true)
  )
)

;; Retrieves complete destination information
(define-read-only (get-destination (destination-id uint))
  (begin
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (ok (map-get? destinations { destination-id: destination-id }))
  )
)

;; Retrieves visitor profile data
(define-read-only (get-visitor-profile (visitor-address principal))
  (map-get? visitor-profiles { visitor-address: visitor-address })
)

;; Retrieves a specific visit record
(define-read-only (get-visit-record (visit-id uint))
  (begin
    (asserts! (> visit-id u0) ERR-NOT-FOUND)
    (ok (map-get? visit-records { visit-id: visit-id }))
  )
)

;; Retrieves daily analytics for a destination
(define-read-only (get-daily-analytics (day-id uint) (destination-id uint))
  (begin
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (asserts! (> day-id u0) ERR-INVALID-NUMBER)
    (ok (map-get? daily-analytics { day-id: day-id, destination-id: destination-id }))
  )
)

;; Retrieves monthly report for a destination
(define-read-only (get-monthly-report (year uint) (month uint) (destination-id uint))
  (begin
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (asserts! (> year u2020) ERR-INVALID-NUMBER)
    (asserts! (and (> month u0) (<= month u12)) ERR-INVALID-NUMBER)
    (ok (map-get? monthly-reports { year: year, month: month, destination-id: destination-id }))
  )
)

;; Retrieves platform-wide statistics
(define-read-only (get-platform-stats)
  {
    total-visitors: (var-get total-visitors),
    total-destinations: (var-get total-destinations),
    total-revenue: (var-get total-revenue),
    next-visit-id: (var-get next-visit-id),
    next-destination-id: (var-get next-destination-id)
  }
)

;; Calculates occupancy rate as a percentage
(define-read-only (get-occupancy-rate (destination-id uint))
  (begin
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (match (map-get? destinations { destination-id: destination-id })
      dest-data (ok (/ (* (get current-occupancy dest-data) u100) (get max-capacity dest-data)))
      ERR-INVALID-DESTINATION-DATA
    )
  )
)

;; Determines visitor loyalty tier based on points
(define-read-only (get-loyalty-tier (visitor-address principal))
  (match (map-get? visitor-profiles { visitor-address: visitor-address })
    visitor-data 
    (let ((points (get loyalty-points visitor-data)))
      (ok (if (>= points u100)
        "platinum"
        (if (>= points u50)
          "gold"
          (if (>= points u20)
            "silver"
            "bronze"
          )
        )
      ))
    )
    ERR-INVALID-VISITOR-DATA
  )
)

;; Calculates popularity score for destination ranking
(define-read-only (get-popularity-score (destination-id uint))
  (begin
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (match (map-get? destinations { destination-id: destination-id })
      dest-data 
      (let (
        (visit-weight (* (get total-visits dest-data) u3))
        (rating-weight (* (get avg-rating dest-data) u2))
        (revenue-weight (/ (get total-revenue dest-data) u1000))
      )
        (ok (+ visit-weight rating-weight revenue-weight))
      )
      ERR-INVALID-DESTINATION-DATA
    )
  )
)

;; Retrieves total visit count for a destination
(define-read-only (get-visit-count (destination-id uint))
  (begin
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (match (map-get? destinations { destination-id: destination-id })
      dest-data (ok (get total-visits dest-data))
      ERR-INVALID-DESTINATION-DATA
    )
  )
)

;; Generates comprehensive analytics report for a destination
(define-read-only (get-analytics-report (destination-id uint))
  (begin
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (match (map-get? destinations { destination-id: destination-id })
      dest-data
      (ok {
        destination-data: dest-data,
        occupancy-rate: (unwrap-panic (get-occupancy-rate destination-id)),
        popularity-score: (unwrap-panic (get-popularity-score destination-id)),
        avg-revenue-per-visit: (if (> (get total-visits dest-data) u0)
          (/ (get total-revenue dest-data) (get total-visits dest-data))
          u0
        )
      })
      ERR-INVALID-DESTINATION-DATA
    )
  )
)