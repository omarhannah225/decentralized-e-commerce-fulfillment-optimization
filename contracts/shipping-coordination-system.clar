;; Shipping Coordination System Smart Contract
;; Manages shipping logistics, carrier selection, route optimization, and delivery coordination

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-carrier-unavailable (err u203))
(define-constant err-route-blocked (err u204))

;; Data Variables
(define-data-var shipment-id-nonce uint u0)
(define-data-var carrier-id-nonce uint u0)
(define-data-var route-id-nonce uint u0)
(define-data-var shipping-stats-total-shipments uint u0)

;; Data Maps

;; Shipping Carriers
(define-map shipping-carriers
  { carrier-id: uint }
  {
    name: (string-ascii 64),
    carrier-type: (string-ascii 32),
    service-areas: (list 15 (string-ascii 32)),
    capacity-limit: uint,
    current-load: uint,
    base-rate: uint,
    speed-rating: uint,
    reliability-score: uint,
    tracking-capability: bool,
    insurance-coverage: uint,
    eco-friendly: bool,
    active-status: bool
  }
)

;; Shipping Routes
(define-map shipping-routes
  { route-id: uint }
  {
    origin: (string-ascii 128),
    destination: (string-ascii 128),
    distance: uint,
    estimated-time: uint,
    route-type: (string-ascii 32),
    traffic-conditions: (string-ascii 16),
    weather-conditions: (string-ascii 16),
    cost-per-km: uint,
    risk-factors: (list 5 (string-ascii 32)),
    optimization-priority: uint,
    route-status: (string-ascii 16)
  }
)

;; Shipments
(define-map shipments
  { shipment-id: uint }
  {
    order-id: uint,
    carrier-id: uint,
    route-id: uint,
    package-details: { weight: uint, dimensions: (string-ascii 32), fragile: bool },
    pickup-address: (string-ascii 256),
    delivery-address: (string-ascii 256),
    estimated-pickup: uint,
    actual-pickup: uint,
    estimated-delivery: uint,
    actual-delivery: uint,
    tracking-number: (string-ascii 64),
    shipment-status: (string-ascii 32),
    delivery-attempts: uint,
    special-instructions: (string-ascii 128),
    cost: uint
  }
)

;; Delivery Zones
(define-map delivery-zones
  { zone-id: uint }
  {
    zone-name: (string-ascii 64),
    geographical-bounds: (string-ascii 256),
    delivery-density: uint,
    average-delivery-time: uint,
    peak-hours: (string-ascii 64),
    zone-difficulty: uint,
    supported-carriers: (list 10 uint),
    zone-active: bool
  }
)

;; Tracking Events
(define-map tracking-events
  { event-id: uint }
  {
    shipment-id: uint,
    event-type: (string-ascii 32),
    location: (string-ascii 128),
    timestamp: uint,
    event-details: (string-ascii 256),
    recorded-by: (string-ascii 64),
    verification-status: (string-ascii 16)
  }
)

;; Performance Analytics
(define-map delivery-performance
  { carrier-id: uint, period: uint }
  {
    total-deliveries: uint,
    successful-deliveries: uint,
    on-time-deliveries: uint,
    average-delivery-time: uint,
    customer-ratings: uint,
    damage-incidents: uint,
    cost-efficiency: uint,
    environmental-impact: uint
  }
)

;; Helper Functions

;; Generate IDs
(define-private (get-next-shipment-id)
  (let ((current-id (var-get shipment-id-nonce)))
    (var-set shipment-id-nonce (+ current-id u1))
    current-id))

(define-private (get-next-carrier-id)
  (let ((current-id (var-get carrier-id-nonce)))
    (var-set carrier-id-nonce (+ current-id u1))
    current-id))

(define-private (get-next-route-id)
  (let ((current-id (var-get route-id-nonce)))
    (var-set route-id-nonce (+ current-id u1))
    current-id))

;; Calculate shipping cost based on multiple factors
(define-private (calculate-shipping-cost (distance uint) (weight uint) (priority uint) (carrier-base-rate uint))
  (let ((base-cost (* distance carrier-base-rate))
        (weight-factor (if (> weight u10) (/ weight u5) u1))
        (priority-multiplier (if (> priority u5) u2 u1)))
    (* base-cost weight-factor priority-multiplier)))

;; Select optimal carrier based on requirements
(define-private (select-optimal-carrier (distance uint) (delivery-urgency uint) (package-value uint))
  ;; Simplified carrier selection - would use AI/ML algorithms in production
  (if (and (> delivery-urgency u8) (> package-value u5000)) u1 u2))

;; Update carrier load
(define-private (update-carrier-load (carrier-id uint) (increase bool))
  (match (map-get? shipping-carriers { carrier-id: carrier-id })
    carrier
    (let ((current-load (get current-load carrier))
          (new-load (if increase (+ current-load u1) 
                      (if (> current-load u0) (- current-load u1) u0))))
      (map-set shipping-carriers
        { carrier-id: carrier-id }
        (merge carrier { current-load: new-load }))
      true)
    false))

;; Calculate delivery score
(define-private (calculate-delivery-score (on-time bool) (condition (string-ascii 16)) (customer-rating uint))
  (let ((time-score (if on-time u40 u10))
        (condition-score (if (is-eq condition "excellent") u30 u15))
        (rating-score (if (>= customer-rating u8) u30 u15)))
    (+ time-score condition-score rating-score)))

;; Public Functions

;; Register shipping carrier
(define-public (register-carrier
  (name (string-ascii 64))
  (carrier-type (string-ascii 32))
  (service-areas (list 15 (string-ascii 32)))
  (capacity-limit uint)
  (base-rate uint)
  (speed-rating uint)
  (insurance-coverage uint)
)
  (let ((carrier-id (get-next-carrier-id)))
    (map-set shipping-carriers
      { carrier-id: carrier-id }
      {
        name: name,
        carrier-type: carrier-type,
        service-areas: service-areas,
        capacity-limit: capacity-limit,
        current-load: u0,
        base-rate: base-rate,
        speed-rating: speed-rating,
        reliability-score: u85,  ;; Default reliability
        tracking-capability: true,
        insurance-coverage: insurance-coverage,
        eco-friendly: false,
        active-status: true
      })
    (ok carrier-id)))

;; Create shipping route
(define-public (create-route
  (origin (string-ascii 128))
  (destination (string-ascii 128))
  (distance uint)
  (estimated-time uint)
  (route-type (string-ascii 32))
  (cost-per-km uint)
)
  (let ((route-id (get-next-route-id)))
    (map-set shipping-routes
      { route-id: route-id }
      {
        origin: origin,
        destination: destination,
        distance: distance,
        estimated-time: estimated-time,
        route-type: route-type,
        traffic-conditions: "normal",
        weather-conditions: "clear",
        cost-per-km: cost-per-km,
        risk-factors: (list),  ;; Empty initially
        optimization-priority: u5,
        route-status: "active"
      })
    (ok route-id)))

;; Create shipment
(define-public (create-shipment
  (order-id uint)
  (package-weight uint)
  (package-dimensions (string-ascii 32))
  (fragile bool)
  (pickup-address (string-ascii 256))
  (delivery-address (string-ascii 256))
  (delivery-urgency uint)
  (package-value uint)
  (special-instructions (string-ascii 128))
)
  (let ((shipment-id (get-next-shipment-id))
        (optimal-carrier (select-optimal-carrier u100 delivery-urgency package-value))  ;; Default distance
        (shipping-cost (calculate-shipping-cost u100 package-weight delivery-urgency u50))
        (tracking-number (unwrap-panic (as-max-len? (concat "TRK" (int-to-ascii shipment-id)) u64))))
    
    ;; Create shipment record
    (map-set shipments
      { shipment-id: shipment-id }
      {
        order-id: order-id,
        carrier-id: optimal-carrier,
        route-id: u1,  ;; Default route
        package-details: { weight: package-weight, dimensions: package-dimensions, fragile: fragile },
        pickup-address: pickup-address,
        delivery-address: delivery-address,
        estimated-pickup: (+ block-height u24),  ;; 24 blocks from now
        actual-pickup: u0,
        estimated-delivery: (+ block-height u168),  ;; 1 week estimate
        actual-delivery: u0,
        tracking-number: tracking-number,
        shipment-status: "created",
        delivery-attempts: u0,
        special-instructions: special-instructions,
        cost: shipping-cost
      })
    
    ;; Update carrier load and stats
    (update-carrier-load optimal-carrier true)
    (var-set shipping-stats-total-shipments (+ (var-get shipping-stats-total-shipments) u1))
    
    (ok shipment-id)))

;; Update shipment status
(define-public (update-shipment-status (shipment-id uint) (new-status (string-ascii 32)))
  (match (map-get? shipments { shipment-id: shipment-id })
    shipment
    (begin
      (map-set shipments
        { shipment-id: shipment-id }
        (merge shipment { shipment-status: new-status }))
      
      ;; If delivered, update carrier load
      (if (is-eq new-status "delivered")
        (update-carrier-load (get carrier-id shipment) false)
        true)
      
      (ok true))
    err-not-found))

;; Complete delivery
(define-public (complete-delivery (shipment-id uint) (delivery-condition (string-ascii 16)) (customer-rating uint))
  (match (map-get? shipments { shipment-id: shipment-id })
    shipment
    (let ((on-time (>= (get estimated-delivery shipment) block-height))
          (delivery-score (calculate-delivery-score on-time delivery-condition customer-rating)))
      
      ;; Update shipment with completion details
      (map-set shipments
        { shipment-id: shipment-id }
        (merge shipment {
          actual-delivery: block-height,
          shipment-status: "delivered"
        }))
      
      ;; Update carrier load
      (update-carrier-load (get carrier-id shipment) false)
      
      (ok delivery-score))
    err-not-found))

;; Record performance metrics
(define-public (record-carrier-performance
  (carrier-id uint)
  (period uint)
  (total-deliveries uint)
  (successful-deliveries uint)
  (on-time-deliveries uint)
  (avg-delivery-time uint)
  (customer-ratings uint)
)
  (let ((success-rate (if (> total-deliveries u0) (/ (* successful-deliveries u100) total-deliveries) u0))
        (cost-efficiency (if (> success-rate u80) u90 u60)))
    (map-set delivery-performance
      { carrier-id: carrier-id, period: period }
      {
        total-deliveries: total-deliveries,
        successful-deliveries: successful-deliveries,
        on-time-deliveries: on-time-deliveries,
        average-delivery-time: avg-delivery-time,
        customer-ratings: customer-ratings,
        damage-incidents: (- total-deliveries successful-deliveries),
        cost-efficiency: cost-efficiency,
        environmental-impact: u70  ;; Default environmental score
      })
    (ok true)))

;; Update route conditions
(define-public (update-route-conditions
  (route-id uint)
  (traffic (string-ascii 16))
  (weather (string-ascii 16))
  (risk-factors (list 5 (string-ascii 32)))
)
  (match (map-get? shipping-routes { route-id: route-id })
    route
    (begin
      (map-set shipping-routes
        { route-id: route-id }
        (merge route {
          traffic-conditions: traffic,
          weather-conditions: weather,
          risk-factors: risk-factors
        }))
      (ok true))
    err-not-found))

;; Read-only Functions

(define-read-only (get-shipment (shipment-id uint))
  (map-get? shipments { shipment-id: shipment-id }))

(define-read-only (get-carrier (carrier-id uint))
  (map-get? shipping-carriers { carrier-id: carrier-id }))

(define-read-only (get-route (route-id uint))
  (map-get? shipping-routes { route-id: route-id }))

(define-read-only (get-carrier-performance (carrier-id uint) (period uint))
  (map-get? delivery-performance { carrier-id: carrier-id, period: period }))

(define-read-only (get-shipping-stats)
  {
    total-shipments: (var-get shipping-stats-total-shipments),
    total-carriers: (var-get carrier-id-nonce),
    total-routes: (var-get route-id-nonce)
  })


;; title: shipping-coordination-system
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

