;; Property Valuation System Smart Contract
;; A comprehensive system for property registration, valuation, and management

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-insufficient-stake (err u105))
(define-constant max-property-id u999999)
(define-constant max-stake u1000000)
(define-constant max-fee u10000)

;; Data Variables
(define-data-var next-property-id uint u1)
(define-data-var min-appraiser-stake uint u1000)
(define-data-var valuation-fee uint u50)

;; Data Maps
(define-map properties
  { property-id: uint }
  {
    owner: principal,
    location: (string-ascii 100),
    property-type: (string-ascii 20),
    size-sqft: uint,
    year-built: uint,
    current-valuation: uint,
    last-updated: uint,
    status: (string-ascii 20)
  })

(define-map appraisers
  { appraiser: principal }
  {
    certified: bool,
    stake: uint,
    reputation-score: uint,
    total-appraisals: uint
  })

(define-map valuations
  { property-id: uint, appraiser: principal }
  {
    valuation-amount: uint,
    timestamp: uint,
    methodology: (string-ascii 50),
    confidence-level: uint
  })

(define-map property-history
  { property-id: uint, sequence: uint }
  {
    previous-valuation: uint,
    new-valuation: uint,
    appraiser: principal,
    timestamp: uint
  })

;; Read-only functions
(define-read-only (get-property (property-id uint))
  (if (and (> property-id u0) (<= property-id max-property-id))
    (map-get? properties { property-id: property-id })
    none))

(define-read-only (get-appraiser (appraiser principal))
  (map-get? appraisers { appraiser: appraiser }))

(define-read-only (get-valuation (property-id uint) (appraiser principal))
  (if (and (> property-id u0) (<= property-id max-property-id))
    (map-get? valuations { property-id: property-id, appraiser: appraiser })
    none))

(define-read-only (get-property-history (property-id uint) (sequence uint))
  (if (and (> property-id u0) (<= property-id max-property-id))
    (map-get? property-history { property-id: property-id, sequence: sequence })
    none))

(define-read-only (get-contract-info)
  {
    next-id: (var-get next-property-id),
    min-stake: (var-get min-appraiser-stake),
    valuation-fee: (var-get valuation-fee),
    owner: contract-owner
  })

(define-read-only (calculate-property-score (size uint) (year uint) (location-factor uint))
  (let ((age (- block-height year))
        (size-score (/ (* size u10) u100))
        (age-penalty (if (> age u50) u20 (/ age u10))))
    (+ size-score location-factor (- u100 age-penalty))))

;; Private functions
(define-private (is-valid-property-type (prop-type (string-ascii 20)))
  (or (is-eq prop-type "residential")
      (is-eq prop-type "commercial")
      (is-eq prop-type "industrial")
      (is-eq prop-type "land")))

(define-private (sanitize-string (input (string-ascii 100)))
  (if (> (len input) u0)
    input
    "unknown"))

(define-private (sanitize-methodology (input (string-ascii 50)))
  (if (> (len input) u0)
    input
    "standard"))

(define-private (validate-property-id (property-id uint))
  (and (> property-id u0) (<= property-id max-property-id)))

(define-private (update-appraiser-reputation (appraiser principal) (performance-score uint))
  (match (map-get? appraisers { appraiser: appraiser })
    current-data
    (let ((new-total (+ (get total-appraisals current-data) u1))
          (current-rep (get reputation-score current-data))
          (new-rep (/ (+ (* current-rep (- new-total u1)) performance-score) new-total)))
      (map-set appraisers
        { appraiser: appraiser }
        (merge current-data { 
          reputation-score: new-rep,
          total-appraisals: new-total 
        }))
      true)
    false))

;; Public functions
(define-public (register-property 
  (location (string-ascii 100))
  (property-type (string-ascii 20))
  (size-sqft uint)
  (year-built uint))
  (let ((property-id (var-get next-property-id))
        (clean-location (sanitize-string location))
        (validated-type property-type))
    (asserts! (is-valid-property-type validated-type) err-invalid-input)
    (asserts! (> size-sqft u0) err-invalid-input)
    (asserts! (and (>= year-built u1900) (<= year-built u2024)) err-invalid-input)
    (asserts! (< property-id max-property-id) err-invalid-input)
    
    (map-set properties
      { property-id: property-id }
      {
        owner: tx-sender,
        location: clean-location,
        property-type: validated-type,
        size-sqft: size-sqft,
        year-built: year-built,
        current-valuation: u0,
        last-updated: block-height,
        status: "registered"
      })
    
    (var-set next-property-id (+ property-id u1))
    (ok property-id)))

(define-public (register-appraiser (stake-amount uint))
  (begin
    (asserts! (and (>= stake-amount (var-get min-appraiser-stake)) (<= stake-amount max-stake)) err-insufficient-stake)
    (asserts! (is-none (map-get? appraisers { appraiser: tx-sender })) err-already-exists)
    
    (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))
    
    (map-set appraisers
      { appraiser: tx-sender }
      {
        certified: true,
        stake: stake-amount,
        reputation-score: u50,
        total-appraisals: u0
      })
    (ok true)))

(define-public (submit-valuation 
  (property-id uint)
  (valuation-amount uint)
  (methodology (string-ascii 50))
  (confidence-level uint))
  (let ((validated-id property-id)
        (clean-methodology (sanitize-methodology methodology))
        (appraiser-data (unwrap! (map-get? appraisers { appraiser: tx-sender }) err-unauthorized))
        (property-data (unwrap! (map-get? properties { property-id: validated-id }) err-not-found)))
    
    (asserts! (validate-property-id validated-id) err-invalid-input)
    (asserts! (get certified appraiser-data) err-unauthorized)
    (asserts! (and (>= confidence-level u1) (<= confidence-level u100)) err-invalid-input)
    (asserts! (> valuation-amount u0) err-invalid-input)
    
    (let ((current-val (get current-valuation property-data)))
      (try! (stx-transfer? (var-get valuation-fee) tx-sender (get owner property-data)))
      
      (map-set valuations
        { property-id: validated-id, appraiser: tx-sender }
        {
          valuation-amount: valuation-amount,
          timestamp: block-height,
          methodology: clean-methodology,
          confidence-level: confidence-level
        })
      
      (let ((new-val (if (is-eq current-val u0) 
                        valuation-amount 
                        (/ (+ current-val valuation-amount) u2))))
        
        (map-set properties
          { property-id: validated-id }
          (merge property-data {
            current-valuation: new-val,
            last-updated: block-height,
            status: "valued"
          }))
        
        (map-set property-history
          { property-id: validated-id, sequence: (get total-appraisals appraiser-data) }
          {
            previous-valuation: current-val,
            new-valuation: new-val,
            appraiser: tx-sender,
            timestamp: block-height
          })
        
        (update-appraiser-reputation tx-sender confidence-level)
        
        (ok new-val)))))

(define-public (update-property-details 
  (property-id uint)
  (new-location (string-ascii 100))
  (new-status (string-ascii 20)))
  (let ((validated-id property-id)
        (clean-location (sanitize-string new-location))
        (property-data (unwrap! (map-get? properties { property-id: validated-id }) err-not-found)))
    (asserts! (validate-property-id validated-id) err-invalid-input)
    (asserts! (is-eq (get owner property-data) tx-sender) err-unauthorized)
    
    (map-set properties
      { property-id: validated-id }
      (merge property-data {
        location: clean-location,
        status: new-status,
        last-updated: block-height
      }))
    (ok true)))

(define-public (transfer-property (property-id uint) (new-owner principal))
  (let ((validated-id property-id)
        (validated-owner new-owner)
        (property-data (unwrap! (map-get? properties { property-id: validated-id }) err-not-found)))
    (asserts! (validate-property-id validated-id) err-invalid-input)
    (asserts! (is-eq (get owner property-data) tx-sender) err-unauthorized)
    (asserts! (not (is-eq validated-owner tx-sender)) err-invalid-input)
    
    (map-set properties
      { property-id: validated-id }
      (merge property-data {
        owner: validated-owner,
        last-updated: block-height,
        status: "transferred"
      }))
    (ok true)))

;; Admin functions
(define-public (update-min-stake (new-stake uint))
  (let ((validated-stake new-stake))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (> validated-stake u0) (<= validated-stake max-stake)) err-invalid-input)
    (var-set min-appraiser-stake validated-stake)
    (ok true)))

(define-public (update-valuation-fee (new-fee uint))
  (let ((validated-fee new-fee))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= validated-fee max-fee) err-invalid-input)
    (var-set valuation-fee validated-fee)
    (ok true)))

(define-public (revoke-appraiser (appraiser principal))
  (let ((validated-appraiser appraiser))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? appraisers { appraiser: validated-appraiser })
      current-data
      (begin
        (map-set appraisers
          { appraiser: validated-appraiser }
          (merge current-data { certified: false }))
        (ok true))
      err-not-found)))