
;; title: ChemTrace
;; version: 1.0.0
;; summary: Supply chain tracking smart contract for chemical product safety and handling verification
;; description: ChemTrace enables transparent tracking of chemical products through the supply chain,
;;              ensuring safety compliance and handling verification at each step.

;; traits
;;

;; token definitions
;;

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-participant (err u103))
(define-constant err-product-exists (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-safety-check-failed (err u106))

;; data vars
(define-data-var next-product-id uint u1)
(define-data-var next-participant-id uint u1)

;; data maps
;; Participant registry (manufacturers, distributors, retailers, etc.)
(define-map participants
  { participant-id: uint }
  {
    name: (string-ascii 50),
    participant-type: (string-ascii 20), ;; "manufacturer", "distributor", "retailer", "regulator"
    wallet-address: principal,
    certification-level: uint, ;; 1-5 safety certification level
    active: bool
  }
)

;; Chemical products registry
(define-map products
  { product-id: uint }
  {
    name: (string-ascii 100),
    chemical-formula: (string-ascii 50),
    cas-number: (string-ascii 20), ;; Chemical Abstracts Service number
    manufacturer-id: uint,
    creation-block: uint,
    hazard-level: uint, ;; 1-5 hazard classification
    safety-data-sheet-hash: (string-ascii 64), ;; IPFS hash or similar
    current-owner-id: uint,
    status: (string-ascii 20) ;; "active", "recalled", "disposed"
  }
)

;; Supply chain tracking - records each transfer/handling event
(define-map supply-chain-events
  { event-id: uint }
  {
    product-id: uint,
    from-participant-id: uint,
    to-participant-id: uint,
    event-type: (string-ascii 20), ;; "transfer", "storage", "processing", "disposal"
    timestamp: uint,
    location: (string-ascii 100),
    handling-conditions: (string-ascii 200),
    safety-verified: bool,
    verifier-id: uint,
    notes: (string-ascii 500)
  }
)

;; Safety compliance records
(define-map safety-records
  { record-id: uint }
  {
    product-id: uint,
    participant-id: uint,
    check-type: (string-ascii 30), ;; "temperature", "containment", "documentation", "handling"
    status: (string-ascii 10), ;; "pass", "fail", "warning"
    timestamp: uint,
    inspector-id: uint,
    details: (string-ascii 300)
  }
)

;; Event counters
(define-data-var next-event-id uint u1)
(define-data-var next-record-id uint u1)

;; public functions

;; Register a new participant in the supply chain
(define-public (register-participant (name (string-ascii 50))
                                   (participant-type (string-ascii 20))
                                   (certification-level uint))
  (let ((participant-id (var-get next-participant-id)))
    (asserts! (> certification-level u0) err-invalid-participant)
    (asserts! (<= certification-level u5) err-invalid-participant)
    (map-set participants
      { participant-id: participant-id }
      {
        name: name,
        participant-type: participant-type,
        wallet-address: tx-sender,
        certification-level: certification-level,
        active: true
      }
    )
    (var-set next-participant-id (+ participant-id u1))
    (ok participant-id)
  )
)

;; Register a new chemical product
(define-public (register-product (name (string-ascii 100))
                               (chemical-formula (string-ascii 50))
                               (cas-number (string-ascii 20))
                               (manufacturer-id uint)
                               (hazard-level uint)
                               (safety-data-sheet-hash (string-ascii 64)))
  (let ((product-id (var-get next-product-id)))
    (asserts! (> hazard-level u0) err-invalid-status)
    (asserts! (<= hazard-level u5) err-invalid-status)
    (asserts! (is-some (map-get? participants { participant-id: manufacturer-id })) err-invalid-participant)

    ;; Verify the registering party is authorized
    (let ((participant (unwrap! (map-get? participants { participant-id: manufacturer-id }) err-not-found)))
      (asserts! (is-eq (get wallet-address participant) tx-sender) err-unauthorized)
    )

    (map-set products
      { product-id: product-id }
      {
        name: name,
        chemical-formula: chemical-formula,
        cas-number: cas-number,
        manufacturer-id: manufacturer-id,
        creation-block: block-height,
        hazard-level: hazard-level,
        safety-data-sheet-hash: safety-data-sheet-hash,
        current-owner-id: manufacturer-id,
        status: "active"
      }
    )
    (var-set next-product-id (+ product-id u1))
    (ok product-id)
  )
)

;; Transfer product ownership in the supply chain
(define-public (transfer-product (product-id uint)
                               (to-participant-id uint)
                               (location (string-ascii 100))
                               (handling-conditions (string-ascii 200))
                               (notes (string-ascii 500)))
  (let ((event-id (var-get next-event-id))
        (product (unwrap! (map-get? products { product-id: product-id }) err-not-found))
        (current-owner-id (get current-owner-id product)))

    ;; Verify sender owns the product
    (let ((owner-participant (unwrap! (map-get? participants { participant-id: current-owner-id }) err-not-found)))
      (asserts! (is-eq (get wallet-address owner-participant) tx-sender) err-unauthorized)
    )

    ;; Verify target participant exists and is active
    (let ((target-participant (unwrap! (map-get? participants { participant-id: to-participant-id }) err-not-found)))
      (asserts! (get active target-participant) err-invalid-participant)
    )

    ;; Update product ownership
    (map-set products
      { product-id: product-id }
      (merge product { current-owner-id: to-participant-id })
    )

    ;; Record supply chain event
    (map-set supply-chain-events
      { event-id: event-id }
      {
        product-id: product-id,
        from-participant-id: current-owner-id,
        to-participant-id: to-participant-id,
        event-type: "transfer",
        timestamp: block-height,
        location: location,
        handling-conditions: handling-conditions,
        safety-verified: false, ;; Will be updated by safety verification
        verifier-id: u0,
        notes: notes
      }
    )

    (var-set next-event-id (+ event-id u1))
    (ok event-id)
  )
)

;; Record safety compliance check
(define-public (record-safety-check (product-id uint)
                                  (participant-id uint)
                                  (check-type (string-ascii 30))
                                  (status (string-ascii 10))
                                  (details (string-ascii 300)))
  (let ((record-id (var-get next-record-id))
        (inspector (unwrap! (get-participant-by-address tx-sender) err-unauthorized)))

    ;; Verify product exists
    (asserts! (is-some (map-get? products { product-id: product-id })) err-not-found)

    ;; Verify participant exists
    (asserts! (is-some (map-get? participants { participant-id: participant-id })) err-invalid-participant)

    ;; Only certified inspectors (level 4+) or regulators can record safety checks
    (asserts! (or (>= (get certification-level inspector) u4)
                  (is-eq (get participant-type inspector) "regulator")) err-unauthorized)

    (map-set safety-records
      { record-id: record-id }
      {
        product-id: product-id,
        participant-id: participant-id,
        check-type: check-type,
        status: status,
        timestamp: block-height,
        inspector-id: (get participant-id inspector),
        details: details
      }
    )

    (var-set next-record-id (+ record-id u1))
    (ok record-id)
  )
)

;; Update product status (recall, disposal, etc.)
(define-public (update-product-status (product-id uint) (new-status (string-ascii 20)))
  (let ((product (unwrap! (map-get? products { product-id: product-id }) err-not-found)))
    ;; Only contract owner or regulators can update product status
    (asserts! (or (is-eq tx-sender contract-owner)
                  (is-authorized-regulator tx-sender)) err-unauthorized)

    (map-set products
      { product-id: product-id }
      (merge product { status: new-status })
    )
    (ok true)
  )
)

;; read only functions

;; Get product information
(define-read-only (get-product (product-id uint))
  (map-get? products { product-id: product-id })
)

;; Get participant information
(define-read-only (get-participant (participant-id uint))
  (map-get? participants { participant-id: participant-id })
)

;; Get participant by wallet address
(define-read-only (get-participant-by-address (wallet principal))
  (fold check-participant-address (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) none)
)

;; Get supply chain event
(define-read-only (get-supply-chain-event (event-id uint))
  (map-get? supply-chain-events { event-id: event-id })
)

;; Get safety record
(define-read-only (get-safety-record (record-id uint))
  (map-get? safety-records { record-id: record-id })
)

;; Check if address is authorized regulator
(define-read-only (is-authorized-regulator (wallet principal))
  (match (get-participant-by-address wallet)
    participant (is-eq (get participant-type participant) "regulator")
    false
  )
)

;; Get product supply chain history (simplified - check if event exists for product)
(define-read-only (get-product-history (product-id uint))
  (get-supply-chain-event u1) ;; Placeholder - returns first event for now
)

;; private functions

;; Helper function for finding participant by address
(define-private (check-participant-address (participant-id uint) (current-match (optional { participant-id: uint, name: (string-ascii 50), participant-type: (string-ascii 20), wallet-address: principal, certification-level: uint, active: bool })))
  (if (is-some current-match)
      current-match
      (match (map-get? participants { participant-id: participant-id })
        participant
        (if (is-eq (get wallet-address participant) tx-sender)
            (some (merge participant { participant-id: participant-id }))
            none)
        none
      )
  )
)
