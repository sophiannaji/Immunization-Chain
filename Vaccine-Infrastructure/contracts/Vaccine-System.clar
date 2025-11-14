;; Immunization Chain: Decentralized Vaccine Distribution & Cold Chain Management Contract
;; This smart contract provides end-to-end vaccine lifecycle management including inventory control,
;; patient immunization tracking, cold chain compliance monitoring, and healthcare provider authorization.
;; All records are immutable and cryptographically secured on the blockchain for transparency and audit trails.

;; Principal address with administrative privileges for system configuration
(define-data-var system-administrator principal tx-sender)

;; Authorization and access control error codes
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-ADMIN-ONLY (err u112))

;; Vaccine inventory management error codes
(define-constant ERR-INVALID-BATCH-DATA (err u101))
(define-constant ERR-BATCH-ALREADY-EXISTS (err u102))
(define-constant ERR-BATCH-NOT-FOUND (err u103))
(define-constant ERR-INSUFFICIENT-STOCK (err u104))
(define-constant ERR-BATCH-EXPIRED (err u108))

;; Patient immunization record error codes
(define-constant ERR-INVALID-PATIENT-ID (err u105))
(define-constant ERR-ALREADY-VACCINATED (err u106))
(define-constant ERR-DOSE-LIMIT-REACHED (err u110))
(define-constant ERR-INSUFFICIENT-INTERVAL (err u111))

;; Cold chain and facility error codes
(define-constant ERR-TEMPERATURE-VIOLATION (err u107))
(define-constant ERR-INVALID-LOCATION (err u109))
(define-constant ERR-INVALID-CAPACITY (err u115))

;; General validation error codes
(define-constant ERR-INVALID-INPUT (err u113))
(define-constant ERR-INVALID-DATE (err u114))

;; Cold storage temperature requirements in Celsius
(define-constant min-safe-storage-temp -70)
(define-constant max-safe-storage-temp 8)

;; Immunization schedule constraints
(define-constant min-days-dose-interval u21)
(define-constant max-doses-allowed u4)

;; Data quality validation thresholds
(define-constant min-text-length u1)
(define-constant max-temp-violations-allowed u2)

;; Maximum collection sizes for list structures
(define-constant max-immunization-history-size u10)
(define-constant max-adverse-events-size u5)
(define-constant max-temperature-log-size u100)

;; Reference to current blockchain block height for timestamping
(define-constant blockchain-timestamp block-height)

;; Vaccine batch inventory with manufacturing metadata and quality control status
(define-map vaccine-inventory
    { batch-identifier: (string-ascii 32) }
    {
        manufacturer-name: (string-ascii 50),
        vaccine-brand: (string-ascii 50),
        manufacture-date: uint,
        expiration-date: uint,
        available-doses: uint,
        storage-temperature: int,
        batch-status: (string-ascii 25),
        temp-violations-count: uint,
        facility-location: (string-ascii 100),
        additional-notes: (string-ascii 500)
    }
)

;; Patient immunization records with comprehensive vaccination history
(define-map immunization-records
    { patient-identifier: (string-ascii 32) }
    {
        dose-history: (list 10 {
            batch-identifier: (string-ascii 32),
            administration-timestamp: uint,
            vaccine-brand: (string-ascii 50),
            dose-sequence-number: uint,
            administering-provider: principal,
            administration-location: (string-ascii 100),
            next-scheduled-dose: (optional uint)
        }),
        doses-received-count: uint,
        reported-adverse-events: (list 5 (string-ascii 200)),
        medical-contraindications: (optional (string-ascii 200))
    }
)

;; Authorized healthcare provider registry with professional credentials
(define-map authorized-providers 
    principal 
    {
        medical-specialty: (string-ascii 25),
        affiliated-institution: (string-ascii 100),
        credential-expiration: uint
    }
)

;; Cold storage facility registry with capacity tracking and temperature monitoring
(define-map cold-storage-locations
    (string-ascii 100)
    {
        physical-address: (string-ascii 200),
        maximum-capacity: uint,
        occupied-capacity: uint,
        temperature-readings: (list 100 {
            timestamp: uint,
            recorded-temperature: int
        })
    }
)

;; Verifies transaction sender is the system administrator
(define-private (verify-admin-privileges)
    (is-eq tx-sender (var-get system-administrator))
)

;; Validates principal address format and ensures it's not a system address
(define-private (validate-principal-address (address principal))
    (and 
        (not (is-eq address tx-sender))
        (not (is-eq address (var-get system-administrator)))
        (match (principal-destruct? address)
            valid-structure true
            invalid-structure false)
    )
)

;; Ensures identifier strings meet minimum length requirements
(define-private (validate-identifier (identifier (string-ascii 32)))
    (> (len identifier) min-text-length)
)

;; Validates short text fields such as status indicators
(define-private (validate-status-label (label (string-ascii 25)))
    (> (len label) min-text-length)
)

;; Validates standard length text fields like product names
(define-private (validate-name-field (name (string-ascii 50)))
    (> (len name) min-text-length)
)

;; Validates location and facility name fields
(define-private (validate-location-field (location (string-ascii 100)))
    (> (len location) min-text-length)
)

;; Validates extended description fields
(define-private (validate-description-field (description (string-ascii 200)))
    (> (len description) min-text-length)
)

;; Confirms timestamp represents a future date
(define-private (validate-future-timestamp (timestamp uint))
    (> timestamp blockchain-timestamp)
)

;; Validates numeric value is greater than zero
(define-private (validate-positive-number (value uint))
    (> value u0)
)

;; Returns the current system administrator principal
(define-read-only (get-system-administrator)
    (ok (var-get system-administrator))
)

;; Verifies if provider has valid, unexpired credentials
(define-read-only (verify-provider-authorization (provider principal))
    (match (map-get? authorized-providers provider)
        provider-credentials 
        (>= (get credential-expiration provider-credentials) blockchain-timestamp)
        false
    )
)

;; Transfers administrative control to new principal address
(define-public (transfer-admin-rights (new-administrator principal))
    (begin
        (asserts! (verify-admin-privileges) ERR-ADMIN-ONLY)
        (asserts! (validate-principal-address new-administrator) ERR-INVALID-INPUT)
        (ok (var-set system-administrator new-administrator))
    )
)

;; Registers new healthcare provider with professional credentials
(define-public (register-healthcare-provider 
    (provider-address principal)
    (specialty (string-ascii 25))
    (institution (string-ascii 100))
    (license-expiration uint))
    (begin
        (asserts! (verify-admin-privileges) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-principal-address provider-address) ERR-INVALID-INPUT)
        (asserts! (validate-status-label specialty) ERR-INVALID-INPUT)
        (asserts! (validate-location-field institution) ERR-INVALID-INPUT)
        (asserts! (validate-future-timestamp license-expiration) ERR-INVALID-DATE)
        (ok (map-set authorized-providers 
            provider-address 
            {
                medical-specialty: specialty,
                affiliated-institution: institution,
                credential-expiration: license-expiration
            }))
    )
)

;; Establishes new cold storage facility in the network
(define-public (establish-storage-facility
    (facility-identifier (string-ascii 100))
    (facility-address (string-ascii 200))
    (storage-capacity uint))
    (begin
        (asserts! (verify-admin-privileges) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-location-field facility-identifier) ERR-INVALID-INPUT)
        (asserts! (validate-description-field facility-address) ERR-INVALID-INPUT)
        (asserts! (validate-positive-number storage-capacity) ERR-INVALID-CAPACITY)
        (ok (map-set cold-storage-locations
            facility-identifier
            {
                physical-address: facility-address,
                maximum-capacity: storage-capacity,
                occupied-capacity: u0,
                temperature-readings: (list)
            }))
    )
)

;; Registers new vaccine batch with complete manufacturing details
(define-public (register-vaccine-batch 
    (batch-identifier (string-ascii 32))
    (manufacturer (string-ascii 50))
    (brand (string-ascii 50))
    (production-timestamp uint)
    (expiration-timestamp uint)
    (dose-quantity uint)
    (storage-temp int)
    (storage-facility (string-ascii 100)))
    (begin
        (asserts! (verify-provider-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-identifier batch-identifier) ERR-INVALID-INPUT)
        (asserts! (validate-name-field manufacturer) ERR-INVALID-INPUT)
        (asserts! (validate-name-field brand) ERR-INVALID-INPUT)
        (asserts! (validate-location-field storage-facility) ERR-INVALID-INPUT)
        (asserts! (is-none (map-get? vaccine-inventory {batch-identifier: batch-identifier})) ERR-BATCH-ALREADY-EXISTS)
        (asserts! (validate-positive-number dose-quantity) ERR-INVALID-BATCH-DATA)
        (asserts! (validate-future-timestamp expiration-timestamp) ERR-INVALID-DATE)
        (asserts! (> expiration-timestamp production-timestamp) ERR-INVALID-BATCH-DATA)
        (asserts! (and (>= storage-temp min-safe-storage-temp) 
                      (<= storage-temp max-safe-storage-temp)) 
                 ERR-TEMPERATURE-VIOLATION)
        
        (ok (map-set vaccine-inventory 
            {batch-identifier: batch-identifier}
            {
                manufacturer-name: manufacturer,
                vaccine-brand: brand,
                manufacture-date: production-timestamp,
                expiration-date: expiration-timestamp,
                available-doses: dose-quantity,
                storage-temperature: storage-temp,
                batch-status: "active",
                temp-violations-count: u0,
                facility-location: storage-facility,
                additional-notes: ""
            }))
    )
)

;; Updates operational status of vaccine batch
(define-public (modify-batch-status
    (batch-identifier (string-ascii 32))
    (updated-status (string-ascii 25)))
    (begin
        (asserts! (verify-provider-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-identifier batch-identifier) ERR-INVALID-INPUT)
        (asserts! (validate-status-label updated-status) ERR-INVALID-INPUT)
        (match (map-get? vaccine-inventory {batch-identifier: batch-identifier})
            batch-data (ok (map-set vaccine-inventory 
                {batch-identifier: batch-identifier}
                (merge batch-data {batch-status: updated-status})))
            ERR-BATCH-NOT-FOUND
        )
    )
)

;; Records temperature violation incident for cold chain tracking
(define-public (record-temperature-violation
    (batch-identifier (string-ascii 32))
    (measured-temperature int))
    (begin
        (asserts! (verify-provider-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-identifier batch-identifier) ERR-INVALID-INPUT)
        (match (map-get? vaccine-inventory {batch-identifier: batch-identifier})
            batch-data (ok (map-set vaccine-inventory 
                {batch-identifier: batch-identifier}
                (merge batch-data {
                    temp-violations-count: (+ (get temp-violations-count batch-data) u1),
                    batch-status: (if (> (get temp-violations-count batch-data) max-temp-violations-allowed) 
                                    "compromised" 
                                    (get batch-status batch-data))
                })))
            ERR-BATCH-NOT-FOUND
        )
    )
)

;; Administers vaccine dose and creates permanent immunization record
(define-public (record-vaccine-administration
    (patient-identifier (string-ascii 32))
    (batch-identifier (string-ascii 32))
    (administration-location (string-ascii 100)))
    (begin
        (asserts! (verify-provider-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-identifier patient-identifier) ERR-INVALID-PATIENT-ID)
        (asserts! (validate-identifier batch-identifier) ERR-INVALID-INPUT)
        (asserts! (validate-location-field administration-location) ERR-INVALID-LOCATION)
        
        (match (map-get? vaccine-inventory {batch-identifier: batch-identifier})
            batch-data (begin
                (asserts! (> (get available-doses batch-data) u0) ERR-INSUFFICIENT-STOCK)
                (asserts! (is-eq (get batch-status batch-data) "active") ERR-INVALID-BATCH-DATA)
                (asserts! (<= blockchain-timestamp (get expiration-date batch-data)) ERR-BATCH-EXPIRED)
                
                (match (map-get? immunization-records {patient-identifier: patient-identifier})
                    existing-record (begin
                        (asserts! (< (get doses-received-count existing-record) max-doses-allowed) 
                                ERR-DOSE-LIMIT-REACHED)
                        (let ((next-dose-number (+ (get doses-received-count existing-record) u1)))
                            (if (> next-dose-number u1)
                                (asserts! (>= (- blockchain-timestamp 
                                    (get administration-timestamp (unwrap-panic (element-at 
                                        (get dose-history existing-record) 
                                        (- next-dose-number u2))))) 
                                    min-days-dose-interval)
                                    ERR-INSUFFICIENT-INTERVAL)
                                true
                            )
                            
                            (map-set vaccine-inventory 
                                {batch-identifier: batch-identifier}
                                (merge batch-data 
                                    {available-doses: (- (get available-doses batch-data) u1)}))
                            
                            (let ((new-dose-record {
                                    batch-identifier: batch-identifier,
                                    administration-timestamp: blockchain-timestamp,
                                    vaccine-brand: (get vaccine-brand batch-data),
                                    dose-sequence-number: next-dose-number,
                                    administering-provider: tx-sender,
                                    administration-location: administration-location,
                                    next-scheduled-dose: (some (+ blockchain-timestamp min-days-dose-interval))
                                })
                                (updated-dose-history (unwrap-panic (as-max-len? 
                                    (append (get dose-history existing-record) new-dose-record) 
                                    u10))))
                                (ok (map-set immunization-records
                                    {patient-identifier: patient-identifier}
                                    {
                                        dose-history: updated-dose-history,
                                        doses-received-count: next-dose-number,
                                        reported-adverse-events: (get reported-adverse-events existing-record),
                                        medical-contraindications: (get medical-contraindications existing-record)
                                    })))))
                    
                    (begin
                        (map-set vaccine-inventory 
                            {batch-identifier: batch-identifier}
                            (merge batch-data 
                                {available-doses: (- (get available-doses batch-data) u1)}))
                        
                        (ok (map-set immunization-records
                            {patient-identifier: patient-identifier}
                            {
                                dose-history: (list 
                                    {
                                        batch-identifier: batch-identifier,
                                        administration-timestamp: blockchain-timestamp,
                                        vaccine-brand: (get vaccine-brand batch-data),
                                        dose-sequence-number: u1,
                                        administering-provider: tx-sender,
                                        administration-location: administration-location,
                                        next-scheduled-dose: (some (+ blockchain-timestamp min-days-dose-interval))
                                    }),
                                doses-received-count: u1,
                                reported-adverse-events: (list),
                                medical-contraindications: none
                            })))
                )
            )
            ERR-BATCH-NOT-FOUND
        )
    )
)

;; Retrieves complete vaccine batch information including quality metrics
(define-read-only (query-batch-details (batch-identifier (string-ascii 32)))
    (map-get? vaccine-inventory {batch-identifier: batch-identifier})
)

;; Retrieves patient's complete immunization history and health data
(define-read-only (query-patient-immunization-record (patient-identifier (string-ascii 32)))
    (map-get? immunization-records {patient-identifier: patient-identifier})
)

;; Retrieves cold storage facility information and monitoring data
(define-read-only (query-facility-details (facility-identifier (string-ascii 100)))
    (map-get? cold-storage-locations facility-identifier)
)

;; Validates if vaccine batch meets safety and availability criteria for administration
(define-read-only (check-batch-eligibility (batch-identifier (string-ascii 32)))
    (match (map-get? vaccine-inventory {batch-identifier: batch-identifier})
        batch-data (and
            (is-eq (get batch-status batch-data) "active")
            (> (get available-doses batch-data) u0)
            (<= blockchain-timestamp (get expiration-date batch-data))
            (<= (get temp-violations-count batch-data) max-temp-violations-allowed))
        false
    )
)