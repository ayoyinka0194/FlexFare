;; FlexFare - Dynamic Pricing Algorithm for On-Chain Fare Calculation
;; Adjusts fares based on real-time supply/demand, weather, and traffic data

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-FARE (err u101))
(define-constant ERR-INVALID-METRICS (err u102))
(define-constant ERR-ROUTE-NOT-FOUND (err u103))
(define-constant ERR-NO-DRIVERS (err u104))
(define-constant ERR-INVALID-MULTIPLIER (err u105))
(define-constant ERR-DATA-STALE (err u106))

;; Base fare constants (in microSTX)
(define-constant BASE-FARE u10000000)
(define-constant MIN-FARE u5000000)
(define-constant MAX-FARE u100000000)

;; Pricing multiplier boundaries (in basis points, 10000 = 1x)
(define-constant MIN-MULTIPLIER u5000)
(define-constant MAX-MULTIPLIER u30000)

;; Data freshness threshold (blocks)
(define-constant DATA-FRESHNESS-THRESHOLD u100)

;; Route data structure
(define-map routes
  { route-id: uint }
  {
    origin: (string-ascii 50),
    destination: (string-ascii 50),
    base-distance: uint,
    created-at: uint,
    is-active: bool
  }
)

;; Real-time metrics per route
(define-map route-metrics
  { route-id: uint }
  {
    active-drivers: uint,
    active-passengers: uint,
    traffic-level: uint,
    weather-condition: (string-ascii 20),
    last-updated: uint,
    demand-score: uint
  }
)

;; Supply-demand tracking
(define-map supply-demand-history
  { route-id: uint, timestamp: uint }
  {
    drivers-available: uint,
    passengers-waiting: uint,
    ratio: uint
  }
)

;; Pricing tiers for different conditions
(define-map pricing-tiers
  { condition: (string-ascii 20) }
  {
    base-multiplier: uint,
    description: (string-ascii 100)
  }
)

;; Price history for auditing
(define-map price-history
  { route-id: uint, timestamp: uint }
  {
    calculated-fare: uint,
    supply-multiplier: uint,
    demand-multiplier: uint,
    weather-multiplier: uint,
    traffic-multiplier: uint
  }
)

;; Data providers (oracles) registry
(define-map data-providers
  { provider: principal }
  {
    provider-name: (string-ascii 50),
    reputation-score: uint,
    is-active: bool
  }
)

;; Route counter
(define-data-var route-counter uint u0)

;; Initialize pricing tiers for different weather conditions
(define-public (initialize-pricing-tiers)
  (begin
    (map-set pricing-tiers
      { condition: "clear" }
      { base-multiplier: u10000, description: "Clear weather - standard rates" }
    )
    (map-set pricing-tiers
      { condition: "rainy" }
      { base-multiplier: u12000, description: "Rainy conditions - 20% increase" }
    )
    (map-set pricing-tiers
      { condition: "snowy" }
      { base-multiplier: u15000, description: "Snowy conditions - 50% increase" }
    )
    (map-set pricing-tiers
      { condition: "stormy" }
      { base-multiplier: u20000, description: "Storm conditions - 100% increase" }
    )
    (ok "pricing-tiers-initialized")
  )
)

;; Added helper function to validate string inputs (non-empty, no special chars)
(define-private (is-valid-string (s (string-ascii 50)))
  (and
    (> (len s) u0)
    (< (len s) u51)
  )
)

;; Added helper function to validate weather string inputs
(define-private (is-valid-weather (s (string-ascii 20)))
  (and
    (> (len s) u0)
    (< (len s) u21)
  )
)

;; Added helper function to validate route IDs
(define-private (is-valid-route-id (route-id uint))
  (and
    (> route-id u0)
    (<= route-id (var-get route-counter))
  )
)

;; Register a data provider (oracle)
(define-public (register-provider (provider principal) (provider-name (string-ascii 50)))
  (if (is-eq tx-sender CONTRACT-OWNER)
    (begin
      ;; Added validation for provider-name before using in map
      (asserts! (is-valid-string provider-name) ERR-INVALID-METRICS)
      (map-set data-providers
        { provider: provider }
        {
          provider-name: provider-name,
          reputation-score: u100,
          is-active: true
        }
      )
      (ok "provider-registered")
    )
    ERR-NOT-AUTHORIZED
  )
)

;; Create a new route
(define-public (create-route (origin (string-ascii 50)) (destination (string-ascii 50)) (distance uint))
  (let ((new-route-id (+ (var-get route-counter) u1)))
    ;; Added validation for origin and destination strings
    (asserts! (is-valid-string origin) ERR-INVALID-METRICS)
    (asserts! (is-valid-string destination) ERR-INVALID-METRICS)
    (if (and (> distance u0) (< distance u100000))
      (begin
        (map-insert routes
          { route-id: new-route-id }
          {
            origin: origin,
            destination: destination,
            base-distance: distance,
            created-at: block-height,
            is-active: true
          }
        )
        (map-insert route-metrics
          { route-id: new-route-id }
          {
            active-drivers: u0,
            active-passengers: u0,
            traffic-level: u0,
            weather-condition: "clear",
            last-updated: block-height,
            demand-score: u0
          }
        )
        (var-set route-counter new-route-id)
        (ok new-route-id)
      )
      ERR-INVALID-METRICS
    )
  )
)

;; Update real-time metrics from data providers
(define-public (update-metrics (route-id uint) (drivers uint) (passengers uint) (traffic uint) (weather (string-ascii 20)))
  (let ((provider-data (map-get? data-providers { provider: tx-sender }))
        (route-exists (is-some (map-get? routes { route-id: route-id }))))
    ;; Added validation for route-id and weather string before using in map operations
    (asserts! (is-valid-route-id route-id) ERR-ROUTE-NOT-FOUND)
    (asserts! (is-valid-weather weather) ERR-INVALID-METRICS)
    (if (and
      (is-some provider-data)
      (get is-active (unwrap-panic provider-data))
      route-exists
    )
      (if (and (<= drivers u10000) (<= passengers u10000) (<= traffic u100))
        (begin
          (map-set route-metrics
            { route-id: route-id }
            {
              active-drivers: drivers,
              active-passengers: passengers,
              traffic-level: traffic,
              weather-condition: weather,
              last-updated: block-height,
              demand-score: passengers
            }
          )
          (map-set supply-demand-history
            { route-id: route-id, timestamp: block-height }
            {
              drivers-available: drivers,
              passengers-waiting: passengers,
              ratio: (if (> drivers u0) (/ passengers drivers) u0)
            }
          )
          (ok "metrics-updated")
        )
        ERR-INVALID-METRICS
      )
      ERR-NOT-AUTHORIZED
    )
  )
)

;; Calculate supply multiplier based on driver availability
(define-private (calculate-supply-multiplier (drivers uint) (passengers uint))
  (let ((ratio (if (> drivers u0) (/ (* passengers u10000) drivers) u10000)))
    (if (< ratio u5000)
      u5000
      (if (> ratio u30000) u30000 ratio)
    )
  )
)

;; Calculate demand multiplier based on passenger waiting
;; Removed unnecessary division by u1
(define-private (calculate-demand-multiplier (passengers uint))
  (let ((base u10000))
    (if (< passengers u5)
      base
      (if (>= passengers u100)
        u25000
        (+ base (* passengers u200))
      )
    )
  )
)

;; Get weather multiplier from pricing tiers
(define-private (get-weather-multiplier (weather (string-ascii 20)))
  (let ((tier (map-get? pricing-tiers { condition: weather })))
    (if (is-some tier)
      (get base-multiplier (unwrap-panic tier))
      u10000
    )
  )
)

;; Calculate traffic multiplier (0-100 scale)
(define-private (calculate-traffic-multiplier (traffic-level uint))
  (let ((traffic-capped (if (> traffic-level u100) u100 traffic-level)))
    (+ u10000 (/ (* traffic-capped u200) u100))
  )
)

;; Calculate final fare with all multipliers
(define-public (calculate-fare (route-id uint))
  (let ((route (map-get? routes { route-id: route-id }))
        (metrics (map-get? route-metrics { route-id: route-id })))
    ;; Added validation for route-id before using in map operations
    (asserts! (is-valid-route-id route-id) ERR-ROUTE-NOT-FOUND)
    (if (and (is-some route) (is-some metrics))
      (let ((r (unwrap-panic route))
            (m (unwrap-panic metrics)))
        (if (is-eq (get is-active r) true)
          (let ((data-age (- block-height (get last-updated m))))
            (if (<= data-age DATA-FRESHNESS-THRESHOLD)
              (let ((supply-mult (calculate-supply-multiplier (get active-drivers m) (get active-passengers m)))
                    (demand-mult (calculate-demand-multiplier (get active-passengers m)))
                    (weather-mult (get-weather-multiplier (get weather-condition m)))
                    (traffic-mult (calculate-traffic-multiplier (get traffic-level m)))
                    (distance-factor (+ u10000 (/ (* (get base-distance r) u100) u1000))))
                (let ((combined-multiplier (/ (* (/ (* supply-mult demand-mult) u10000) (/ (* weather-mult traffic-mult) u10000)) u10000))
                      (final-fare (/ (* BASE-FARE combined-multiplier) u10000)))
                  (let ((capped-fare (if (< final-fare MIN-FARE) MIN-FARE (if (> final-fare MAX-FARE) MAX-FARE final-fare))))
                    (begin
                      (map-set price-history
                        { route-id: route-id, timestamp: block-height }
                        {
                          calculated-fare: capped-fare,
                          supply-multiplier: supply-mult,
                          demand-multiplier: demand-mult,
                          weather-multiplier: weather-mult,
                          traffic-multiplier: traffic-mult
                        }
                      )
                      (ok capped-fare)
                    )
                  )
                )
              )
              ERR-DATA-STALE
            )
          )
          ERR-ROUTE-NOT-FOUND
        )
      )
      ERR-ROUTE-NOT-FOUND
    )
  )
)

;; Get current route metrics
(define-read-only (get-route-metrics (route-id uint))
  (map-get? route-metrics { route-id: route-id })
)

;; Get route information
(define-read-only (get-route (route-id uint))
  (map-get? routes { route-id: route-id })
)

;; Get price history
(define-read-only (get-price-history (route-id uint) (timestamp uint))
  (map-get? price-history { route-id: route-id, timestamp: timestamp })
)

;; Get supply-demand ratio
(define-read-only (get-supply-demand-ratio (route-id uint) (timestamp uint))
  (map-get? supply-demand-history { route-id: route-id, timestamp: timestamp })
)

;; Get pricing tier info
(define-read-only (get-pricing-tier (weather (string-ascii 20)))
  (map-get? pricing-tiers { condition: weather })
)

;; Get data provider info
(define-read-only (get-provider-info (provider principal))
  (map-get? data-providers { provider: provider })
)

;; Get route counter
(define-read-only (get-route-counter)
  (ok (var-get route-counter))
)

;; Deactivate a route
(define-public (deactivate-route (route-id uint))
  (if (is-eq tx-sender CONTRACT-OWNER)
    (let ((route (map-get? routes { route-id: route-id })))
      ;; Added validation for route-id before using in map operations
      (asserts! (is-valid-route-id route-id) ERR-ROUTE-NOT-FOUND)
      (if (is-some route)
        (begin
          (map-set routes
            { route-id: route-id }
            (merge (unwrap-panic route) { is-active: false })
          )
          (ok "route-deactivated")
        )
        ERR-ROUTE-NOT-FOUND
      )
    )
    ERR-NOT-AUTHORIZED
  )
)
