;; De Botanical Ledger Protocol
;; Advanced distributed system for botanical specimen digitization with cryptographic validation
;; Enables secure scientific collaboration through decentralized plant record management
;; Implements molecular-level authentication for research integrity and provenance verification

;; ===============================
;; SYSTEM CONSTANTS AND ERROR DEFINITIONS
;; ===============================

;; Administrative Authority Configuration
(define-constant SYSTEM_ADMINISTRATOR tx-sender)

;; Protocol Error Response Codes
(define-constant ERROR_ACCESS_DENIED (err u700))
(define-constant ERROR_RECORD_NOT_FOUND (err u701))
(define-constant ERROR_DUPLICATE_ENTRY (err u702))
(define-constant ERROR_INVALID_NOMENCLATURE (err u703))
(define-constant ERROR_MEASUREMENT_OUT_OF_RANGE (err u704))
(define-constant ERROR_INSUFFICIENT_PRIVILEGES (err u705))

;; Global Registry Counter for Sequential Identification
(define-data-var specimen-counter uint u0)

;; ===============================
;; PRIMARY DATA STORAGE ARCHITECTURE
;; ===============================

;; Botanical Specimen Master Registry
(define-map botanical-specimen-registry
  { specimen-id: uint }
  {
    scientific-name: (string-ascii 80),
    record-keeper: principal,
    measurement-data: uint,
    registration-block: uint,
    scientific-description: (string-ascii 256),
    genetic-identifiers: (list 8 (string-ascii 40))
  }
)

;; Research Access Control Matrix
(define-map research-access-permissions
  { specimen-id: uint, researcher: principal }
  { access-granted: bool }
)

;; ===============================
;; INTERNAL VALIDATION MECHANISMS
;; ===============================

;; Verification function for genetic marker format compliance
(define-private (validate-genetic-markers (marker-list (list 8 (string-ascii 40))))
  (and
    (> (len marker-list) u0)
    (<= (len marker-list) u8)
    (is-eq (len (filter validate-single-marker marker-list)) (len marker-list))
  )
)

;; Individual genetic marker validation logic
(define-private (validate-single-marker (marker (string-ascii 40)))
  (and 
    (> (len marker) u0)
    (< (len marker) u41)
  )
)

;; Registry existence verification utility
(define-private (specimen-record-exists (specimen-id uint))
  (is-some (map-get? botanical-specimen-registry { specimen-id: specimen-id }))
)

;; Record ownership authentication function
(define-private (verify-record-ownership (specimen-id uint) (owner principal))
  (match (map-get? botanical-specimen-registry { specimen-id: specimen-id })
    record-data (is-eq (get record-keeper record-data) owner)
    false
  )
)

;; Measurement data extraction utility
(define-private (get-specimen-measurement (specimen-id uint))
  (default-to u0 
    (get measurement-data 
      (map-get? botanical-specimen-registry { specimen-id: specimen-id })
    )
  )
)

;; ===============================
;; CORE SPECIMEN MANAGEMENT OPERATIONS
;; ===============================

;; Primary specimen registration interface with comprehensive validation
(define-public (register-botanical-specimen (scientific-name (string-ascii 80)) (measurements uint) (description (string-ascii 256)) (genetic-markers (list 8 (string-ascii 40))))
  (let
    (
      (new-specimen-id (+ (var-get specimen-counter) u1))
    )
    ;; Scientific nomenclature validation protocols
    (asserts! (> (len scientific-name) u0) ERROR_INVALID_NOMENCLATURE)
    (asserts! (< (len scientific-name) u81) ERROR_INVALID_NOMENCLATURE)

    ;; Morphometric measurement boundary checks
    (asserts! (> measurements u0) ERROR_MEASUREMENT_OUT_OF_RANGE)
    (asserts! (< measurements u2000000000) ERROR_MEASUREMENT_OUT_OF_RANGE)

    ;; Scientific description format verification
    (asserts! (> (len description) u0) ERROR_INVALID_NOMENCLATURE)
    (asserts! (< (len description) u257) ERROR_INVALID_NOMENCLATURE)

    ;; Genetic marker format compliance check
    (asserts! (validate-genetic-markers genetic-markers) ERROR_INVALID_NOMENCLATURE)

    ;; Commit new specimen record to blockchain registry
    (map-insert botanical-specimen-registry
      { specimen-id: new-specimen-id }
      {
        scientific-name: scientific-name,
        record-keeper: tx-sender,
        measurement-data: measurements,
        registration-block: block-height,
        scientific-description: description,
        genetic-identifiers: genetic-markers
      }
    )

    ;; Initialize access control permissions for registrant
    (map-insert research-access-permissions
      { specimen-id: new-specimen-id, researcher: tx-sender }
      { access-granted: true }
    )

    ;; Update global specimen counter
    (var-set specimen-counter new-specimen-id)
    (ok new-specimen-id)
  )
)

;; Alternative registration pathway with equivalent functionality
(define-public (create-specimen-entry (scientific-name (string-ascii 80)) (measurements uint) (description (string-ascii 256)) (genetic-markers (list 8 (string-ascii 40))))
  (let
    (
      (entry-id (+ (var-get specimen-counter) u1))
    )
    ;; Nomenclature compliance verification
    (asserts! (> (len scientific-name) u0) ERROR_INVALID_NOMENCLATURE)
    (asserts! (< (len scientific-name) u81) ERROR_INVALID_NOMENCLATURE)

    ;; Measurement range validation
    (asserts! (> measurements u0) ERROR_MEASUREMENT_OUT_OF_RANGE)
    (asserts! (< measurements u2000000000) ERROR_MEASUREMENT_OUT_OF_RANGE)

    ;; Description format validation
    (asserts! (> (len description) u0) ERROR_INVALID_NOMENCLATURE)
    (asserts! (< (len description) u257) ERROR_INVALID_NOMENCLATURE)

    ;; Genetic marker structure validation
    (asserts! (validate-genetic-markers genetic-markers) ERROR_INVALID_NOMENCLATURE)

    ;; Insert validated specimen into distributed ledger
    (map-insert botanical-specimen-registry
      { specimen-id: entry-id }
      {
        scientific-name: scientific-name,
        record-keeper: tx-sender,
        measurement-data: measurements,
        registration-block: block-height,
        scientific-description: description,
        genetic-identifiers: genetic-markers
      }
    )

    ;; Establish initial research access privileges
    (map-insert research-access-permissions
      { specimen-id: entry-id, researcher: tx-sender }
      { access-granted: true }
    )

    ;; Increment global identification sequence
    (var-set specimen-counter entry-id)
    (ok entry-id)
  )
)

;; Comprehensive specimen record modification interface
(define-public (modify-specimen-record (specimen-id uint) (updated-name (string-ascii 80)) (updated-measurements uint) (updated-description (string-ascii 256)) (updated-markers (list 8 (string-ascii 40))))
  (let
    (
      (current-record (unwrap! (map-get? botanical-specimen-registry { specimen-id: specimen-id }) ERROR_RECORD_NOT_FOUND))
    )
    ;; Registry existence and ownership verification
    (asserts! (specimen-record-exists specimen-id) ERROR_RECORD_NOT_FOUND)
    (asserts! (is-eq (get record-keeper current-record) tx-sender) ERROR_INSUFFICIENT_PRIVILEGES)

    ;; Updated nomenclature validation
    (asserts! (> (len updated-name) u0) ERROR_INVALID_NOMENCLATURE)
    (asserts! (< (len updated-name) u81) ERROR_INVALID_NOMENCLATURE)

    ;; Updated measurement validation
    (asserts! (> updated-measurements u0) ERROR_MEASUREMENT_OUT_OF_RANGE)
    (asserts! (< updated-measurements u2000000000) ERROR_MEASUREMENT_OUT_OF_RANGE)

    ;; Updated description validation
    (asserts! (> (len updated-description) u0) ERROR_INVALID_NOMENCLATURE)
    (asserts! (< (len updated-description) u257) ERROR_INVALID_NOMENCLATURE)

    ;; Updated genetic markers validation
    (asserts! (validate-genetic-markers updated-markers) ERROR_INVALID_NOMENCLATURE)

    ;; Apply modifications to existing registry entry
    (map-set botanical-specimen-registry
      { specimen-id: specimen-id }
      (merge current-record { 
        scientific-name: updated-name, 
        measurement-data: updated-measurements, 
        scientific-description: updated-description, 
        genetic-identifiers: updated-markers 
      })
    )
    (ok true)
  )
)

;; Permanent specimen record removal functionality
(define-public (remove-specimen-record (specimen-id uint))
  (let
    (
      (target-record (unwrap! (map-get? botanical-specimen-registry { specimen-id: specimen-id }) ERROR_RECORD_NOT_FOUND))
    )
    ;; Verify record existence and removal authorization
    (asserts! (specimen-record-exists specimen-id) ERROR_RECORD_NOT_FOUND)
    (asserts! (is-eq (get record-keeper target-record) tx-sender) ERROR_INSUFFICIENT_PRIVILEGES)

    ;; Execute permanent record deletion from distributed registry
    (map-delete botanical-specimen-registry { specimen-id: specimen-id })
    (ok true)
  )
)

;; ===============================
;; DATA RETRIEVAL AND QUERY INTERFACES
;; ===============================

;; Optimized basic specimen information retrieval
(define-public (get-specimen-summary (specimen-id uint))
  (let
    (
      (record-data (unwrap! (map-get? botanical-specimen-registry { specimen-id: specimen-id }) ERROR_RECORD_NOT_FOUND))
    )
    ;; Return essential specimen identification data
    (ok {
      scientific-name: (get scientific-name record-data),
      record-keeper: (get record-keeper record-data),
      measurement-data: (get measurement-data record-data)
    })
  )
)

;; Complete specimen visualization data compilation
(define-public (compile-specimen-visualization (specimen-id uint))
  (let
    (
      (full-record (unwrap! (map-get? botanical-specimen-registry { specimen-id: specimen-id }) ERROR_RECORD_NOT_FOUND))
    )
    ;; Generate comprehensive display package
    (ok {
      nomenclature: (get scientific-name full-record),
      custodian: (get record-keeper full-record),
      morphometry: (get measurement-data full-record),
      annotation: (get scientific-description full-record),
      markers: (get genetic-identifiers full-record)
    })
  )
)

;; Minimal specimen identification for citation purposes
(define-public (get-specimen-citation (specimen-id uint))
  (let
    (
      (citation-record (unwrap! (map-get? botanical-specimen-registry { specimen-id: specimen-id }) ERROR_RECORD_NOT_FOUND))
    )
    ;; Provide citation-ready minimal information
    (ok {
      scientific-name: (get scientific-name citation-record),
      record-keeper: (get record-keeper citation-record)
    })
  )
)

;; Scientific description field extraction utility
(define-public (extract-scientific-description (specimen-id uint))
  (let
    (
      (description-record (unwrap! (map-get? botanical-specimen-registry { specimen-id: specimen-id }) ERROR_RECORD_NOT_FOUND))
    )
    (ok (get scientific-description description-record))
  )
)

;; Research interface visualization package generator
(define-public (generate-research-display (specimen-id uint))
  (let
    (
      (display-data (unwrap! (map-get? botanical-specimen-registry { specimen-id: specimen-id }) ERROR_RECORD_NOT_FOUND))
    )
    ;; Construct research interface compatible data structure
    (ok {
      interface-section: "Botanical Specimen Research Display",
      scientific-name: (get scientific-name display-data),
      record-keeper: (get record-keeper display-data),
      scientific-description: (get scientific-description display-data),
      genetic-identifiers: (get genetic-identifiers display-data)
    })
  )
)

;; ===============================
;; VALIDATION AND UTILITY FUNCTIONS
;; ===============================

;; Comprehensive parameter validation for specimen registration
(define-public (validate-registration-inputs (scientific-name (string-ascii 80)) (measurements uint) (description (string-ascii 256)) (genetic-markers (list 8 (string-ascii 40))))
  (begin
    ;; Scientific nomenclature standards verification
    (asserts! (> (len scientific-name) u0) ERROR_INVALID_NOMENCLATURE)
    (asserts! (< (len scientific-name) u81) ERROR_INVALID_NOMENCLATURE)

    ;; Morphometric measurement range verification
    (asserts! (> measurements u0) ERROR_MEASUREMENT_OUT_OF_RANGE)
    (asserts! (< measurements u2000000000) ERROR_MEASUREMENT_OUT_OF_RANGE)

    ;; Scientific description format verification
    (asserts! (> (len description) u0) ERROR_INVALID_NOMENCLATURE)
    (asserts! (< (len description) u257) ERROR_INVALID_NOMENCLATURE)

    ;; Genetic marker structure verification
    (asserts! (validate-genetic-markers genetic-markers) ERROR_INVALID_NOMENCLATURE)
    (ok true)
  )
)

