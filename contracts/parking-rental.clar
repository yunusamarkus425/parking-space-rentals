;; Parking Space Rental System
;; A decentralized platform for tokenizing and renting parking spaces

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-price (err u104))
(define-constant err-invalid-time (err u105))
(define-constant err-space-unavailable (err u106))
(define-constant err-insufficient-payment (err u107))
(define-constant err-reservation-active (err u108))
(define-constant err-reservation-expired (err u109))
(define-constant err-invalid-rating (err u110))
(define-constant err-already-rated (err u111))
(define-constant err-not-renter (err u112))
(define-constant err-cannot-cancel (err u113))
(define-constant err-invalid-capacity (err u114))
(define-constant err-transfer-failed (err u115))

;; Data Variables
(define-data-var space-nonce uint u0)
(define-data-var reservation-nonce uint u0)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee
(define-data-var total-platform-revenue uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map parking-spaces
    { space-id: uint }
    {
        owner: principal,
        location-hash: (string-ascii 64),
        hourly-rate: uint,
        daily-rate: uint,
        capacity: uint,
        is-active: bool,
        total-bookings: uint,
        total-revenue: uint,
        rating-sum: uint,
        rating-count: uint,
        amenities: (string-ascii 256),
        created-at: uint
    }
)

(define-map reservations
    { reservation-id: uint }
    {
        space-id: uint,
        renter: principal,
        start-time: uint,
        end-time: uint,
        total-cost: uint,
        payment-held: uint,
        status: (string-ascii 20),
        created-at: uint,
        completed-at: uint,
        cancelled-at: uint
    }
)

(define-map space-availability
    { space-id: uint, time-slot: uint }
    { reserved-capacity: uint }
)

(define-map user-reservations
    { user: principal, reservation-id: uint }
    { exists: bool }
)

(define-map space-ownership
    { owner: principal, space-id: uint }
    { exists: bool }
)

(define-map reservation-ratings
    { reservation-id: uint }
    {
        renter-rating: uint,
        owner-rating: uint,
        renter-rated: bool,
        owner-rated: bool,
        renter-comment: (string-ascii 256),
        owner-comment: (string-ascii 256)
    }
)

(define-map user-statistics
    { user: principal }
    {
        total-reservations: uint,
        total-spent: uint,
        total-earned: uint,
        spaces-owned: uint,
        average-rating: uint
    }
)

;; Read-only functions
(define-read-only (get-parking-space (space-id uint))
    (map-get? parking-spaces { space-id: space-id })
)

(define-read-only (get-reservation (reservation-id uint))
    (map-get? reservations { reservation-id: reservation-id })
)

(define-read-only (get-space-availability (space-id uint) (time-slot uint))
    (default-to { reserved-capacity: u0 }
        (map-get? space-availability { space-id: space-id, time-slot: time-slot })
    )
)

(define-read-only (get-user-stats (user principal))
    (default-to {
        total-reservations: u0,
        total-spent: u0,
        total-earned: u0,
        spaces-owned: u0,
        average-rating: u0
    }
    (map-get? user-statistics { user: user }))
)

(define-read-only (get-platform-fee)
    (var-get platform-fee-percentage)
)

(define-read-only (get-total-platform-revenue)
    (var-get total-platform-revenue)
)

(define-read-only (calculate-rental-cost (space-id uint) (hours uint))
    (match (map-get? parking-spaces { space-id: space-id })
        space-data
            (if (>= hours u24)
                (ok (* (get daily-rate space-data) (/ hours u24)))
                (ok (* (get hourly-rate space-data) hours))
            )
        err-not-found
    )
)

(define-read-only (is-space-available (space-id uint) (time-slot uint) (capacity-needed uint))
    (match (map-get? parking-spaces { space-id: space-id })
        space-data
            (let (
                (reserved (get reserved-capacity (get-space-availability space-id time-slot)))
                (total-capacity (get capacity space-data))
            )
            (ok (<= (+ reserved capacity-needed) total-capacity))
            )
        err-not-found
    )
)

(define-read-only (get-space-rating (space-id uint))
    (match (map-get? parking-spaces { space-id: space-id })
        space-data
            (if (> (get rating-count space-data) u0)
                (ok (/ (get rating-sum space-data) (get rating-count space-data)))
                (ok u0)
            )
        err-not-found
    )
)

(define-read-only (is-contract-paused)
    (var-get contract-paused)
)

;; Private functions
(define-private (calculate-platform-fee (amount uint))
    (/ (* amount (var-get platform-fee-percentage)) u100)
)

(define-private (update-user-stats (user principal) (spent uint) (earned uint) (is-owner bool))
    (let (
        (current-stats (get-user-stats user))
    )
    (begin
        (map-set user-statistics
            { user: user }
            {
                total-reservations: (if is-owner 
                    (get total-reservations current-stats)
                    (+ (get total-reservations current-stats) u1)
                ),
                total-spent: (+ (get total-spent current-stats) spent),
                total-earned: (+ (get total-earned current-stats) earned),
                spaces-owned: (get spaces-owned current-stats),
                average-rating: (get average-rating current-stats)
            }
        )
        true
    ))
)

;; Public functions
(define-public (register-parking-space 
    (location-hash (string-ascii 64))
    (hourly-rate uint)
    (daily-rate uint)
    (capacity uint)
    (amenities (string-ascii 256))
)
    (let (
        (space-id (+ (var-get space-nonce) u1))
        (current-stats (get-user-stats tx-sender))
    )
    (asserts! (not (var-get contract-paused)) err-owner-only)
    (asserts! (> hourly-rate u0) err-invalid-price)
    (asserts! (> daily-rate u0) err-invalid-price)
    (asserts! (> capacity u0) err-invalid-capacity)
    
    (map-set parking-spaces
        { space-id: space-id }
        {
            owner: tx-sender,
            location-hash: location-hash,
            hourly-rate: hourly-rate,
            daily-rate: daily-rate,
            capacity: capacity,
            is-active: true,
            total-bookings: u0,
            total-revenue: u0,
            rating-sum: u0,
            rating-count: u0,
            amenities: amenities,
            created-at: burn-block-height
        }
    )
    
    (map-set space-ownership
        { owner: tx-sender, space-id: space-id }
        { exists: true }
    )
    
    (map-set user-statistics
        { user: tx-sender }
        (merge current-stats { spaces-owned: (+ (get spaces-owned current-stats) u1) })
    )
    
    (var-set space-nonce space-id)
    (ok space-id))
)

(define-public (create-reservation
    (space-id uint)
    (start-time uint)
    (end-time uint)
    (payment uint)
)
    (let (
        (reservation-id (+ (var-get reservation-nonce) u1))
        (space-data (unwrap! (map-get? parking-spaces { space-id: space-id }) err-not-found))
        (duration-hours (/ (- end-time start-time) u3600))
        (rental-cost (unwrap! (calculate-rental-cost space-id duration-hours) err-invalid-price))
        (platform-fee (calculate-platform-fee rental-cost))
        (total-cost (+ rental-cost platform-fee))
    )
    (asserts! (not (var-get contract-paused)) err-owner-only)
    (asserts! (get is-active space-data) err-space-unavailable)
    (asserts! (< start-time end-time) err-invalid-time)
    (asserts! (>= payment total-cost) err-insufficient-payment)
    (asserts! (not (is-eq tx-sender (get owner space-data))) err-unauthorized)
    
    (try! (stx-transfer? payment tx-sender (as-contract tx-sender)))
    
    (map-set reservations
        { reservation-id: reservation-id }
        {
            space-id: space-id,
            renter: tx-sender,
            start-time: start-time,
            end-time: end-time,
            total-cost: total-cost,
            payment-held: payment,
            status: "active",
            created-at: burn-block-height,
            completed-at: u0,
            cancelled-at: u0
        }
    )
    
    (map-set user-reservations
        { user: tx-sender, reservation-id: reservation-id }
        { exists: true }
    )
    
    (update-user-stats tx-sender total-cost u0 false)
    
    (var-set reservation-nonce reservation-id)
    (ok reservation-id))
)

(define-public (complete-reservation (reservation-id uint))
    (let (
        (reservation-data (unwrap! (map-get? reservations { reservation-id: reservation-id }) err-not-found))
        (space-data (unwrap! (map-get? parking-spaces { space-id: (get space-id reservation-data) }) err-not-found))
        (rental-amount (get total-cost reservation-data))
        (platform-fee (calculate-platform-fee rental-amount))
        (owner-payment (- rental-amount platform-fee))
    )
    (asserts! (is-eq (get status reservation-data) "active") err-reservation-expired)
    (asserts! (>= burn-block-height (get end-time reservation-data)) err-reservation-active)
    
    (try! (as-contract (stx-transfer? owner-payment tx-sender (get owner space-data))))
    
    (var-set total-platform-revenue (+ (var-get total-platform-revenue) platform-fee))
    
    (map-set reservations
        { reservation-id: reservation-id }
        (merge reservation-data { 
            status: "completed",
            completed-at: burn-block-height
        })
    )
    
    (map-set parking-spaces
        { space-id: (get space-id reservation-data) }
        (merge space-data {
            total-bookings: (+ (get total-bookings space-data) u1),
            total-revenue: (+ (get total-revenue space-data) owner-payment)
        })
    )
    
    (update-user-stats (get owner space-data) u0 owner-payment true)
    
    (ok true))
)

(define-public (cancel-reservation (reservation-id uint))
    (let (
        (reservation-data (unwrap! (map-get? reservations { reservation-id: reservation-id }) err-not-found))
        (refund-amount (get payment-held reservation-data))
    )
    (asserts! (is-eq tx-sender (get renter reservation-data)) err-not-renter)
    (asserts! (is-eq (get status reservation-data) "active") err-cannot-cancel)
    (asserts! (< burn-block-height (get start-time reservation-data)) err-cannot-cancel)
    
    (try! (as-contract (stx-transfer? refund-amount tx-sender (get renter reservation-data))))
    
    (map-set reservations
        { reservation-id: reservation-id }
        (merge reservation-data {
            status: "cancelled",
            cancelled-at: burn-block-height
        })
    )
    
    (ok true))
)

(define-public (rate-reservation (reservation-id uint) (rating uint) (comment (string-ascii 256)))
    (let (
        (reservation-data (unwrap! (map-get? reservations { reservation-id: reservation-id }) err-not-found))
        (space-data (unwrap! (map-get? parking-spaces { space-id: (get space-id reservation-data) }) err-not-found))
        (is-renter (is-eq tx-sender (get renter reservation-data)))
        (is-owner (is-eq tx-sender (get owner space-data)))
        (existing-rating (default-to {
            renter-rating: u0,
            owner-rating: u0,
            renter-rated: false,
            owner-rated: false,
            renter-comment: "",
            owner-comment: ""
        } (map-get? reservation-ratings { reservation-id: reservation-id })))
    )
    (asserts! (is-eq (get status reservation-data) "completed") err-reservation-active)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
    (asserts! (or is-renter is-owner) err-unauthorized)
    
    (if is-renter
        (begin
            (asserts! (not (get renter-rated existing-rating)) err-already-rated)
            (map-set parking-spaces
                { space-id: (get space-id reservation-data) }
                (merge space-data {
                    rating-sum: (+ (get rating-sum space-data) rating),
                    rating-count: (+ (get rating-count space-data) u1)
                })
            )
            (map-set reservation-ratings
                { reservation-id: reservation-id }
                (merge existing-rating {
                    renter-rating: rating,
                    renter-rated: true,
                    renter-comment: comment
                })
            )
        )
        (begin
            (asserts! (not (get owner-rated existing-rating)) err-already-rated)
            (map-set reservation-ratings
                { reservation-id: reservation-id }
                (merge existing-rating {
                    owner-rating: rating,
                    owner-rated: true,
                    owner-comment: comment
                })
            )
        )
    )
    
    (ok true))
)

(define-public (update-space-pricing (space-id uint) (hourly-rate uint) (daily-rate uint))
    (let (
        (space-data (unwrap! (map-get? parking-spaces { space-id: space-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner space-data)) err-unauthorized)
    (asserts! (> hourly-rate u0) err-invalid-price)
    (asserts! (> daily-rate u0) err-invalid-price)
    
    (map-set parking-spaces
        { space-id: space-id }
        (merge space-data {
            hourly-rate: hourly-rate,
            daily-rate: daily-rate
        })
    )
    
    (ok true))
)

(define-public (toggle-space-availability (space-id uint))
    (let (
        (space-data (unwrap! (map-get? parking-spaces { space-id: space-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner space-data)) err-unauthorized)
    
    (map-set parking-spaces
        { space-id: space-id }
        (merge space-data {
            is-active: (not (get is-active space-data))
        })
    )
    
    (ok true))
)

(define-public (pause-contract)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set contract-paused true)
        (ok true)
    )
)

(define-public (resume-contract)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set contract-paused false)
        (ok true)
    )
)

(define-public (withdraw-platform-fees (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= amount (var-get total-platform-revenue)) err-insufficient-payment)
        (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
        (var-set total-platform-revenue (- (var-get total-platform-revenue) amount))
        (ok true)
    )
)

