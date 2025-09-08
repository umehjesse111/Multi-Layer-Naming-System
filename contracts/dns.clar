;; Multi-Layer Naming System (MLNS)
;; A decentralized naming service for the Stacks ecosystem
;; Version: 1.0.0

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-name-not-found (err u102))
(define-constant err-name-already-exists (err u103))
(define-constant err-invalid-name (err u104))
(define-constant err-insufficient-payment (err u105))
(define-constant err-name-expired (err u106))
(define-constant err-resolver-not-found (err u107))

;; Data Variables
(define-data-var base-registration-fee uint u1000000) ;; 1 STX in microSTX
(define-data-var renewal-fee uint u500000) ;; 0.5 STX in microSTX
(define-data-var registration-period uint u52560) ;; ~1 year in blocks (assuming 10min blocks)
(define-data-var grace-period uint u2628) ;; ~30 days grace period

;; Data Maps
(define-map names
    { name: (string-ascii 64) }
    {
        owner: principal,
        resolver: (optional principal),
        registered-at: uint,
        expires-at: uint,
        renewal-count: uint
    }
)

(define-map reverse-records
    { owner: principal }
    { primary-name: (string-ascii 64) }
)

(define-map resolvers
    { resolver: principal }
    { 
        name: (string-ascii 64),
        is-active: bool,
        records: (list 10 { record-type: (string-ascii 32), value: (string-ascii 256) })
    }
)

(define-map subnames
    { 
        parent: (string-ascii 64),
        subdomain: (string-ascii 64)
    }
    {
        owner: principal,
        resolver: (optional principal),
        created-at: uint
    }
)

(define-map authorized-operators
    { owner: principal, operator: principal }
    { authorized: bool }
)

;; Private Functions
(define-private (is-name-valid (name (string-ascii 64)))
    (and
        (> (len name) u2)
        (<= (len name) u64)
        (not (is-eq name ""))
    )
)

(define-private (is-name-available (name (string-ascii 64)))
    (match (map-get? names { name: name })
        registration false
        true
    )
)

(define-private (is-name-expired (name (string-ascii 64)))
    (match (map-get? names { name: name })
        registration (>= block-height (get expires-at registration))
        true
    )
)

(define-private (is-authorized (name (string-ascii 64)) (user principal))
    (match (map-get? names { name: name })
        registration 
            (or 
                (is-eq (get owner registration) user)
                (default-to false (get authorized (map-get? authorized-operators { owner: (get owner registration), operator: user })))
            )
        false
    )
)

(define-private (calculate-registration-fee (name (string-ascii 64)))
    (let ((name-length (len name)))
        (if (<= name-length u3)
            (* (var-get base-registration-fee) u10) ;; Premium for 3 char names
            (if (<= name-length u4)
                (* (var-get base-registration-fee) u5) ;; Premium for 4 char names
                (var-get base-registration-fee) ;; Standard fee for 5+ char names
            )
        )
    )
)

;; Public Functions

;; Register a new name
(define-public (register-name (name (string-ascii 64)) (owner principal))
    (let 
        (
            (registration-fee (calculate-registration-fee name))
            (expires-at (+ block-height (var-get registration-period)))
        )
        (asserts! (is-name-valid name) err-invalid-name)
        (asserts! (or (is-name-available name) (is-name-expired name)) err-name-already-exists)
        (try! (stx-transfer? registration-fee tx-sender contract-owner))
        
        (map-set names
            { name: name }
            {
                owner: owner,
                resolver: none,
                registered-at: block-height,
                expires-at: expires-at,
                renewal-count: u0
            }
        )
        (ok true)
    )
)

;; Set resolver for a name
(define-public (set-resolver (name (string-ascii 64)) (resolver principal))
    (let ((registration (unwrap! (map-get? names { name: name }) err-name-not-found)))
        (asserts! (is-authorized name tx-sender) err-not-authorized)
        (asserts! (not (is-name-expired name)) err-name-expired)
        
        (map-set names
            { name: name }
            (merge registration { resolver: (some resolver) })
        )
        (ok true)
    )
)

;; Set multiple DNS records through resolver
(define-public (set-records (name (string-ascii 64)) (records (list 10 { record-type: (string-ascii 32), value: (string-ascii 256) })))
    (let ((registration (unwrap! (map-get? names { name: name }) err-name-not-found)))
        (asserts! (is-authorized name tx-sender) err-not-authorized)
        (asserts! (not (is-name-expired name)) err-name-expired)
        
        (map-set resolvers
            { resolver: tx-sender }
            {
                name: name,
                is-active: true,
                records: records
            }
        )
        (ok true)
    )
)

;; Set primary name for reverse resolution
(define-public (set-primary-name (name (string-ascii 64)))
    (let ((registration (unwrap! (map-get? names { name: name }) err-name-not-found)))
        (asserts! (is-eq (get owner registration) tx-sender) err-not-authorized)
        (asserts! (not (is-name-expired name)) err-name-expired)
        
        (map-set reverse-records
            { owner: tx-sender }
            { primary-name: name }
        )
        (ok true)
    )
)

;; Authorize operator
(define-public (set-approval-for-all (operator principal) (approved bool))
    (begin
        (map-set authorized-operators
            { owner: tx-sender, operator: operator }
            { authorized: approved }
        )
        (ok true)
    )
)

;; Admin Functions

;; Set registration fee (owner only)
(define-public (set-base-registration-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set base-registration-fee new-fee)
        (ok true)
    )
)

;; Set renewal fee (owner only)
(define-public (set-renewal-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set renewal-fee new-fee)
        (ok true)
    )
)

;; Set registration period (owner only)
(define-public (set-registration-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set registration-period new-period)
        (ok true)
    )
)

;; Read-only Functions

;; Get name information
(define-read-only (get-name-info (name (string-ascii 64)))
    (map-get? names { name: name })
)

;; Get primary name for address
(define-read-only (get-primary-name (owner principal))
    (get primary-name (map-get? reverse-records { owner: owner }))
)

;; Get resolver records
(define-read-only (get-resolver-records (resolver principal))
    (map-get? resolvers { resolver: resolver })
)

;; Get subdomain info
(define-read-only (get-subdomain-info (parent (string-ascii 64)) (subdomain (string-ascii 64)))
    (map-get? subnames { parent: parent, subdomain: subdomain })
)

;; Check if name is available
(define-read-only (is-available (name (string-ascii 64)))
    (and (is-name-valid name) (is-name-available name))
)

;; Get registration cost
(define-read-only (get-registration-cost (name (string-ascii 64)))
    (calculate-registration-fee name)
)

;; Check authorization
(define-read-only (is-approved-for-all (owner principal) (operator principal))
    (default-to false (get authorized (map-get? authorized-operators { owner: owner, operator: operator })))
)