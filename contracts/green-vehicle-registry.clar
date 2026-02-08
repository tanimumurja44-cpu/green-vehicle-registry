;; Green Vehicle Registry Smart Contract
;; A blockchain-based system for registering electric vehicles and tracking carbon savings through NFTs

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-vehicle (err u104))
(define-constant err-vehicle-inactive (err u105))
(define-constant err-invalid-parameters (err u106))
(define-constant err-transfer-failed (err u107))

;; Carbon emission constants (in grams per mile)
(define-constant gasoline-emissions u404) ;; Average gas vehicle CO2 emissions per mile
(define-constant electric-emissions u120)  ;; Average EV CO2 emissions per mile (grid-dependent)
(define-constant co2-savings-per-mile u284) ;; Net savings: 404 - 120 = 284g CO2/mile

;; Data Variables
(define-data-var vehicle-nft-counter uint u0)
(define-data-var total-carbon-saved uint u0)
(define-data-var registry-active bool true)

;; Data Maps

;; Vehicle metadata storage
(define-map vehicles
  { vehicle-id: uint }
  {
    vin: (string-ascii 17),
    make: (string-ascii 50),
    model: (string-ascii 50),
    year: uint,
    battery-capacity: uint,
    expected-annual-mileage: uint,
    efficiency-rating: uint,
    registration-date: uint,
    current-mileage: uint,
    is-active: bool,
    total-co2-saved: uint
  }
)

;; NFT ownership tracking
(define-map vehicle-ownership
  { vehicle-id: uint }
  { owner: principal }
)

;; VIN to vehicle-id mapping for lookups
(define-map vin-registry
  { vin: (string-ascii 17) }
  { vehicle-id: uint }
)

;; Owner vehicle count
(define-map owner-vehicle-count
  { owner: principal }
  { count: uint }
)

;; Vehicle transfer history
(define-map transfer-history
  { vehicle-id: uint, transfer-index: uint }
  {
    from: principal,
    to: principal,
    timestamp: uint
  }
)

(define-map vehicle-transfer-count
  { vehicle-id: uint }
  { count: uint }
)

;; Mileage update tracking
(define-map mileage-updates
  { vehicle-id: uint, update-index: uint }
  {
    previous-mileage: uint,
    new-mileage: uint,
    timestamp: uint,
    updated-by: principal
  }
)

(define-map mileage-update-count
  { vehicle-id: uint }
  { count: uint }
)

;; Private Functions

;; Calculate annual carbon savings for a vehicle
(define-private (calculate-annual-savings (annual-mileage uint))
  (let
    (
      (savings-grams (* annual-mileage co2-savings-per-mile))
    )
    savings-grams
  )
)

;; Calculate total carbon saved based on current mileage
(define-private (calculate-total-savings (total-mileage uint))
  (let
    (
      (total-grams (* total-mileage co2-savings-per-mile))
    )
    total-grams
  )
)

;; Validate vehicle parameters
(define-private (validate-vehicle-data 
    (vin (string-ascii 17))
    (year uint)
    (battery-capacity uint)
    (mileage uint)
    (efficiency uint))
  (and
    (> (len vin) u0)
    (>= year u2010)
    (<= year u2030)
    (> battery-capacity u0)
    (<= battery-capacity u200)
    (> mileage u0)
    (<= mileage u100000)
    (> efficiency u0)
    (<= efficiency u10)
  )
)

;; Get transfer count for vehicle
(define-private (get-transfer-count (vehicle-id uint))
  (default-to u0
    (get count (map-get? vehicle-transfer-count { vehicle-id: vehicle-id }))
  )
)

;; Get mileage update count for vehicle
(define-private (get-mileage-count (vehicle-id uint))
  (default-to u0
    (get count (map-get? mileage-update-count { vehicle-id: vehicle-id }))
  )
)

;; Get owner's vehicle count
(define-private (get-owner-count (owner principal))
  (default-to u0
    (get count (map-get? owner-vehicle-count { owner: owner }))
  )
)

;; Public Functions

;; Register a new electric vehicle and mint NFT certificate
(define-public (register-vehicle
    (vin (string-ascii 17))
    (make (string-ascii 50))
    (model (string-ascii 50))
    (year uint)
    (battery-capacity uint)
    (expected-annual-mileage uint)
    (efficiency-rating uint))
  (let
    (
      (new-vehicle-id (+ (var-get vehicle-nft-counter) u1))
      (caller tx-sender)
      (current-time stacks-block-height)
    )
    ;; Validate input parameters
    (asserts! (validate-vehicle-data vin year battery-capacity expected-annual-mileage efficiency-rating)
      err-invalid-parameters)
    
    ;; Check VIN doesn't already exist
    (asserts! (is-none (map-get? vin-registry { vin: vin }))
      err-already-exists)
    
    ;; Check registry is active
    (asserts! (var-get registry-active) err-vehicle-inactive)
    
    ;; Create vehicle record
    (map-set vehicles
      { vehicle-id: new-vehicle-id }
      {
        vin: vin,
        make: make,
        model: model,
        year: year,
        battery-capacity: battery-capacity,
        expected-annual-mileage: expected-annual-mileage,
        efficiency-rating: efficiency-rating,
        registration-date: current-time,
        current-mileage: u0,
        is-active: true,
        total-co2-saved: u0
      }
    )
    
    ;; Set ownership
    (map-set vehicle-ownership
      { vehicle-id: new-vehicle-id }
      { owner: caller }
    )
    
    ;; Register VIN
    (map-set vin-registry
      { vin: vin }
      { vehicle-id: new-vehicle-id }
    )
    
    ;; Update owner's vehicle count
    (map-set owner-vehicle-count
      { owner: caller }
      { count: (+ (get-owner-count caller) u1) }
    )
    
    ;; Increment counter
    (var-set vehicle-nft-counter new-vehicle-id)
    
    (ok new-vehicle-id)
  )
)

;; Transfer vehicle ownership to another principal
(define-public (transfer-vehicle (vehicle-id uint) (new-owner principal))
  (let
    (
      (vehicle-owner (unwrap! (get-vehicle-owner vehicle-id) err-not-found))
      (caller tx-sender)
      (transfer-count (get-transfer-count vehicle-id))
      (current-time stacks-block-height)
    )
    ;; Verify caller is current owner
    (asserts! (is-eq caller vehicle-owner) err-unauthorized)
    
    ;; Verify vehicle exists and is active
    (asserts! (is-vehicle-active vehicle-id) err-vehicle-inactive)
    
    ;; Update ownership
    (map-set vehicle-ownership
      { vehicle-id: vehicle-id }
      { owner: new-owner }
    )
    
    ;; Record transfer history
    (map-set transfer-history
      { vehicle-id: vehicle-id, transfer-index: transfer-count }
      {
        from: caller,
        to: new-owner,
        timestamp: current-time
      }
    )
    
    ;; Update transfer count
    (map-set vehicle-transfer-count
      { vehicle-id: vehicle-id }
      { count: (+ transfer-count u1) }
    )
    
    ;; Update vehicle counts for both parties
    (map-set owner-vehicle-count
      { owner: caller }
      { count: (- (get-owner-count caller) u1) }
    )
    
    (map-set owner-vehicle-count
      { owner: new-owner }
      { count: (+ (get-owner-count new-owner) u1) }
    )
    
    (ok true)
  )
)

;; Update vehicle mileage and recalculate carbon savings
(define-public (update-mileage (vehicle-id uint) (new-mileage uint))
  (let
    (
      (vehicle-owner (unwrap! (get-vehicle-owner vehicle-id) err-not-found))
      (vehicle-data (unwrap! (map-get? vehicles { vehicle-id: vehicle-id }) err-not-found))
      (caller tx-sender)
      (update-count (get-mileage-count vehicle-id))
      (current-time stacks-block-height)
      (previous-mileage (get current-mileage vehicle-data))
      (new-total-savings (calculate-total-savings new-mileage))
      (savings-delta (- new-total-savings (get total-co2-saved vehicle-data)))
    )
    ;; Verify caller is owner
    (asserts! (is-eq caller vehicle-owner) err-unauthorized)
    
    ;; Verify vehicle is active
    (asserts! (get is-active vehicle-data) err-vehicle-inactive)
    
    ;; Verify new mileage is greater than current
    (asserts! (> new-mileage previous-mileage) err-invalid-parameters)
    
    ;; Update vehicle data
    (map-set vehicles
      { vehicle-id: vehicle-id }
      (merge vehicle-data {
        current-mileage: new-mileage,
        total-co2-saved: new-total-savings
      })
    )
    
    ;; Record mileage update
    (map-set mileage-updates
      { vehicle-id: vehicle-id, update-index: update-count }
      {
        previous-mileage: previous-mileage,
        new-mileage: new-mileage,
        timestamp: current-time,
        updated-by: caller
      }
    )
    
    ;; Update mileage count
    (map-set mileage-update-count
      { vehicle-id: vehicle-id }
      { count: (+ update-count u1) }
    )
    
    ;; Update global carbon savings
    (var-set total-carbon-saved (+ (var-get total-carbon-saved) savings-delta))
    
    (ok new-total-savings)
  )
)

;; Deactivate a vehicle (mark as no longer in service)
(define-public (deactivate-vehicle (vehicle-id uint))
  (let
    (
      (vehicle-owner (unwrap! (get-vehicle-owner vehicle-id) err-not-found))
      (vehicle-data (unwrap! (map-get? vehicles { vehicle-id: vehicle-id }) err-not-found))
      (caller tx-sender)
    )
    ;; Verify caller is owner
    (asserts! (is-eq caller vehicle-owner) err-unauthorized)
    
    ;; Verify vehicle is currently active
    (asserts! (get is-active vehicle-data) err-vehicle-inactive)
    
    ;; Deactivate vehicle
    (map-set vehicles
      { vehicle-id: vehicle-id }
      (merge vehicle-data { is-active: false })
    )
    
    (ok true)
  )
)

;; Reactivate a vehicle
(define-public (reactivate-vehicle (vehicle-id uint))
  (let
    (
      (vehicle-owner (unwrap! (get-vehicle-owner vehicle-id) err-not-found))
      (vehicle-data (unwrap! (map-get? vehicles { vehicle-id: vehicle-id }) err-not-found))
      (caller tx-sender)
    )
    ;; Verify caller is owner
    (asserts! (is-eq caller vehicle-owner) err-unauthorized)
    
    ;; Verify vehicle is currently inactive
    (asserts! (not (get is-active vehicle-data)) err-invalid-parameters)
    
    ;; Reactivate vehicle
    (map-set vehicles
      { vehicle-id: vehicle-id }
      (merge vehicle-data { is-active: true })
    )
    
    (ok true)
  )
)

;; Admin function to toggle registry status
(define-public (set-registry-status (active bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set registry-active active)
    (ok true)
  )
)

;; Read-Only Functions

;; Get complete vehicle information
(define-read-only (get-vehicle-info (vehicle-id uint))
  (ok (unwrap! (map-get? vehicles { vehicle-id: vehicle-id }) err-not-found))
)

;; Get vehicle owner
(define-read-only (get-vehicle-owner (vehicle-id uint))
  (ok (get owner (unwrap! (map-get? vehicle-ownership { vehicle-id: vehicle-id }) err-not-found)))
)

;; Get vehicle ID by VIN
(define-read-only (get-vehicle-by-vin (vin (string-ascii 17)))
  (ok (unwrap! (map-get? vin-registry { vin: vin }) err-not-found))
)

;; Check if vehicle is active
(define-read-only (is-vehicle-active (vehicle-id uint))
  (match (map-get? vehicles { vehicle-id: vehicle-id })
    vehicle-data (get is-active vehicle-data)
    false
  )
)

;; Get total number of registered vehicles
(define-read-only (get-total-vehicles)
  (ok (var-get vehicle-nft-counter))
)

;; Get total carbon saved across all vehicles (in grams)
(define-read-only (get-total-carbon-saved)
  (ok (var-get total-carbon-saved))
)

;; Get registry status
(define-read-only (get-registry-status)
  (ok (var-get registry-active))
)

;; Verify ownership of a vehicle
(define-read-only (verify-ownership (vehicle-id uint) (claimed-owner principal))
  (match (map-get? vehicle-ownership { vehicle-id: vehicle-id })
    ownership-data (ok (is-eq (get owner ownership-data) claimed-owner))
    err-not-found
  )
)

;; Get owner's total vehicle count
(define-read-only (get-owner-vehicle-count (owner principal))
  (ok (get-owner-count owner))
)

;; Calculate projected annual carbon savings for a vehicle
(define-read-only (get-projected-annual-savings (vehicle-id uint))
  (match (map-get? vehicles { vehicle-id: vehicle-id })
    vehicle-data
      (ok (calculate-annual-savings (get expected-annual-mileage vehicle-data)))
    err-not-found
  )
)

;; Get current carbon savings for a vehicle
(define-read-only (get-vehicle-carbon-savings (vehicle-id uint))
  (match (map-get? vehicles { vehicle-id: vehicle-id })
    vehicle-data (ok (get total-co2-saved vehicle-data))
    err-not-found
  )
)

;; Get transfer history for a vehicle
(define-read-only (get-transfer-history (vehicle-id uint) (transfer-index uint))
  (ok (unwrap! (map-get? transfer-history { vehicle-id: vehicle-id, transfer-index: transfer-index }) err-not-found))
)

;; Get total number of transfers for a vehicle
(define-read-only (get-vehicle-transfer-count (vehicle-id uint))
  (ok (get-transfer-count vehicle-id))
)

;; Get mileage update history
(define-read-only (get-mileage-update (vehicle-id uint) (update-index uint))
  (ok (unwrap! (map-get? mileage-updates { vehicle-id: vehicle-id, update-index: update-index }) err-not-found))
)

;; Get total mileage updates for a vehicle
(define-read-only (get-mileage-update-count (vehicle-id uint))
  (ok (get-mileage-count vehicle-id))
)

;; Get registry statistics
(define-read-only (get-registry-statistics)
  (ok {
    total-vehicles: (var-get vehicle-nft-counter),
    total-carbon-saved-grams: (var-get total-carbon-saved),
    registry-active: (var-get registry-active),
    co2-savings-per-mile: co2-savings-per-mile
  })
)

;; Calculate carbon savings in metric tons (for easier reading)
(define-read-only (get-carbon-savings-metric-tons (vehicle-id uint))
  (match (map-get? vehicles { vehicle-id: vehicle-id })
    vehicle-data
      (let
        (
          (grams (get total-co2-saved vehicle-data))
          ;; Convert grams to metric tons (1 metric ton = 1,000,000 grams)
          (metric-tons (/ grams u1000000))
        )
        (ok metric-tons)
      )
    err-not-found
  )
)

;; title: green-vehicle-registry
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

