;; Verification Registry Smart Contract
;; Healthcare Provider Registry and Verification System
;; Manages authorized providers and verification processes for VaxPass

;; ===== CONSTANTS =====

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-not-found (err u301))
(define-constant err-unauthorized (err u302))
(define-constant err-invalid-input (err u303))
(define-constant err-already-registered (err u304))
(define-constant err-not-authorized (err u305))
(define-constant err-insufficient-reputation (err u306))
(define-constant err-verification-pending (err u307))
(define-constant err-invalid-verification-level (err u308))

;; Verification levels
(define-constant verification-pending "pending")
(define-constant verification-basic "basic")
(define-constant verification-standard "standard")
(define-constant verification-premium "premium")
(define-constant verification-revoked "revoked")

;; Minimum reputation scores
(define-constant min-reputation-basic u50)
(define-constant min-reputation-standard u75)
(define-constant min-reputation-premium u90)

;; ===== DATA VARIABLES =====

(define-data-var total-providers uint u0)
(define-data-var total-authorized-providers uint u0)
(define-data-var total-vaccinations-issued uint u0)
(define-data-var system-reputation-threshold uint u60)

;; ===== DATA MAPS =====

;; Healthcare provider profiles
(define-map healthcare-providers
  principal
  {
    name: (string-ascii 100),
    institution: (string-ascii 150),
    license-number: (string-ascii 50),
    license-type: (string-ascii 50),
    contact-info: (string-ascii 200),
    registration-date: uint,
    verification-level: (string-ascii 30),
    authorized: bool,
    reputation-score: uint,
    total-vaccinations-issued: uint,
    total-reports: uint,
    last-activity: uint
  }
)

;; Provider verification applications
(define-map verification-applications
  principal
  {
    applicant: principal,
    requested-level: (string-ascii 30),
    application-date: uint,
    supporting-documents: (string-ascii 500),
    status: (string-ascii 20),
    reviewer: (optional principal),
    review-date: (optional uint)
  }
)

;; Provider endorsements (peer-to-peer)
(define-map provider-endorsements
  {endorser: principal, endorsed: principal}
  {
    endorsement-date: uint,
    comments: (string-ascii 300),
    score: uint
  }
)

;; Fraud reports against providers
(define-map fraud-reports
  {reporter: principal, reported-provider: principal, report-id: uint}
  {
    report-date: uint,
    description: (string-ascii 500),
    evidence: (optional (string-ascii 500)),
    status: (string-ascii 20),
    resolved: bool,
    resolution-date: (optional uint)
  }
)

;; System administrators with different permissions
(define-map system-administrators
  principal
  {
    name: (string-ascii 50),
    permissions: (string-ascii 50),
    appointed-date: uint,
    active: bool
  }
)

;; Vaccination statistics by provider
(define-map provider-statistics
  principal
  {
    total-issued: uint,
    monthly-issued: uint,
    last-month-reset: uint,
    average-rating: uint,
    compliance-score: uint
  }
)

;; Regional provider counts
(define-map regional-statistics
  (string-ascii 50)
  uint
)

;; Report tracking
(define-data-var next-report-id uint u1)

;; ===== PRIVATE FUNCTIONS =====

;; Calculate reputation score based on various factors
(define-private (calculate-reputation-score 
    (base-score uint) 
    (endorsements uint) 
    (reports uint) 
    (vaccinations-issued uint)
  )
  (let
    (
      (endorsement-bonus (* endorsements u5))
      (report-penalty (* reports u10))
      (activity-bonus (if (> vaccinations-issued u100) u10 (/ vaccinations-issued u10)))
    )
    (let
      (
        (calculated-score (+ (+ base-score endorsement-bonus) activity-bonus))
        (final-score (if (>= calculated-score report-penalty) 
                       (- calculated-score report-penalty) 
                       u0))
      )
      (if (> final-score u100) u100 final-score)
    )
  )
)

;; Validate verification level
(define-private (is-valid-verification-level (level (string-ascii 30)))
  (or
    (is-eq level verification-pending)
    (is-eq level verification-basic)
    (is-eq level verification-standard)
    (is-eq level verification-premium)
    (is-eq level verification-revoked)
  )
)

;; Check if provider meets requirements for verification level
(define-private (meets-verification-requirements (provider principal) (level (string-ascii 30)))
  (match (map-get? healthcare-providers provider)
    provider-data
    (let
      (
        (reputation (get reputation-score provider-data))
      )
      (if (is-eq level verification-basic)
        (>= reputation min-reputation-basic)
        (if (is-eq level verification-standard)
          (>= reputation min-reputation-standard)
          (if (is-eq level verification-premium)
            (>= reputation min-reputation-premium)
            true
          )
        )
      )
    )
    false
  )
)

;; Update system statistics
(define-private (update-system-stats (increment-vaccinations bool))
  (begin
    (if increment-vaccinations
      (var-set total-vaccinations-issued (+ (var-get total-vaccinations-issued) u1))
      true
    )
    (ok true)
  )
)

;; ===== PUBLIC FUNCTIONS =====

;; Register a new healthcare provider
(define-public (register-healthcare-provider
    (name (string-ascii 100))
    (institution (string-ascii 150))
    (license-number (string-ascii 50))
    (license-type (string-ascii 50))
    (contact-info (string-ascii 200))
  )
  (let
    (
      (provider tx-sender)
    )
    ;; Check if provider is already registered
    (asserts! (is-none (map-get? healthcare-providers provider)) err-already-registered)
    
    ;; Validate input parameters
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (> (len institution) u0) err-invalid-input)
    (asserts! (> (len license-number) u0) err-invalid-input)
    (asserts! (> (len license-type) u0) err-invalid-input)
    
    ;; Register the provider
    (map-set healthcare-providers
      provider
      {
        name: name,
        institution: institution,
        license-number: license-number,
        license-type: license-type,
        contact-info: contact-info,
        registration-date: stacks-block-height,
        verification-level: verification-pending,
        authorized: false,
        reputation-score: u50, ;; Starting reputation
        total-vaccinations-issued: u0,
        total-reports: u0,
        last-activity: stacks-block-height
      }
    )
    
    ;; Initialize provider statistics
    (map-set provider-statistics
      provider
      {
        total-issued: u0,
        monthly-issued: u0,
        last-month-reset: stacks-block-height,
        average-rating: u0,
        compliance-score: u100
      }
    )
    
    ;; Update total providers count
    (var-set total-providers (+ (var-get total-providers) u1))
    
    (print {action: "provider-registered", provider: provider, name: name, institution: institution})
    (ok true)
  )
)

;; Apply for verification level upgrade
(define-public (apply-for-verification
    (requested-level (string-ascii 30))
    (supporting-documents (string-ascii 500))
  )
  (let
    (
      (applicant tx-sender)
    )
    ;; Check if provider is registered
    (asserts! (is-some (map-get? healthcare-providers applicant)) err-not-found)
    
    ;; Validate verification level
    (asserts! (is-valid-verification-level requested-level) err-invalid-verification-level)
    
    ;; Check if provider meets requirements
    (asserts! (meets-verification-requirements applicant requested-level) err-insufficient-reputation)
    
    ;; Create verification application
    (map-set verification-applications
      applicant
      {
        applicant: applicant,
        requested-level: requested-level,
        application-date: stacks-block-height,
        supporting-documents: supporting-documents,
        status: "pending",
        reviewer: none,
        review-date: none
      }
    )
    
    (print {action: "verification-application-submitted", applicant: applicant, level: requested-level})
    (ok true)
  )
)

;; Authorize a healthcare provider (admin function)
(define-public (authorize-provider (provider principal) (verification-level (string-ascii 30)))
  (let
    (
      (provider-data (unwrap! (map-get? healthcare-providers provider) err-not-found))
    )
    ;; Only contract owner or system admin can authorize
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Validate verification level
    (asserts! (is-valid-verification-level verification-level) err-invalid-verification-level)
    
    ;; Update provider authorization
    (map-set healthcare-providers
      provider
      (merge provider-data
        {
          authorized: true,
          verification-level: verification-level
        }
      )
    )
    
    ;; Update authorized providers count
    (var-set total-authorized-providers (+ (var-get total-authorized-providers) u1))
    
    (print {action: "provider-authorized", provider: provider, level: verification-level})
    (ok true)
  )
)

;; Endorse another healthcare provider
(define-public (endorse-provider
    (endorsed-provider principal)
    (score uint)
    (comments (string-ascii 300))
  )
  (let
    (
      (endorser tx-sender)
      (endorser-data (unwrap! (map-get? healthcare-providers endorser) err-not-found))
      (endorsed-data (unwrap! (map-get? healthcare-providers endorsed-provider) err-not-found))
    )
    ;; Only authorized providers can endorse others
    (asserts! (get authorized endorser-data) err-not-authorized)
    
    ;; Validate endorsement score (1-10)
    (asserts! (and (>= score u1) (<= score u10)) err-invalid-input)
    
    ;; Cannot endorse yourself
    (asserts! (not (is-eq endorser endorsed-provider)) err-invalid-input)
    
    ;; Record the endorsement
    (map-set provider-endorsements
      {endorser: endorser, endorsed: endorsed-provider}
      {
        endorsement-date: stacks-block-height,
        comments: comments,
        score: score
      }
    )
    
    ;; Update endorsed provider's reputation
    (let
      (
        (current-reputation (get reputation-score endorsed-data))
        (total-vaccinations (get total-vaccinations-issued endorsed-data))
        (total-reports (get total-reports endorsed-data))
        (new-reputation (calculate-reputation-score current-reputation u1 total-reports total-vaccinations))
      )
      (map-set healthcare-providers
        endorsed-provider
        (merge endorsed-data {reputation-score: new-reputation})
      )
    )
    
    (print {action: "provider-endorsed", endorser: endorser, endorsed: endorsed-provider, score: score})
    (ok true)
  )
)

;; Report fraudulent activity
(define-public (report-fraudulent-activity
    (reported-provider principal)
    (description (string-ascii 500))
    (evidence (optional (string-ascii 500)))
  )
  (let
    (
      (reporter tx-sender)
      (report-id (var-get next-report-id))
    )
    ;; Check if reported provider exists
    (asserts! (is-some (map-get? healthcare-providers reported-provider)) err-not-found)
    
    ;; Validate description
    (asserts! (> (len description) u0) err-invalid-input)
    
    ;; Create fraud report
    (map-set fraud-reports
      {reporter: reporter, reported-provider: reported-provider, report-id: report-id}
      {
        report-date: stacks-block-height,
        description: description,
        evidence: evidence,
        status: "pending",
        resolved: false,
        resolution-date: none
      }
    )
    
    ;; Update provider's report count
    (let
      (
        (provider-data (unwrap-panic (map-get? healthcare-providers reported-provider)))
        (new-reports (+ (get total-reports provider-data) u1))
      )
      (map-set healthcare-providers
        reported-provider
        (merge provider-data {total-reports: new-reports})
      )
    )
    
    ;; Increment report ID
    (var-set next-report-id (+ report-id u1))
    
    (print {action: "fraud-reported", reporter: reporter, reported-provider: reported-provider, report-id: report-id})
    (ok report-id)
  )
)

;; Update provider information
(define-public (update-provider-info
    (name (string-ascii 100))
    (contact-info (string-ascii 200))
  )
  (let
    (
      (provider tx-sender)
      (provider-data (unwrap! (map-get? healthcare-providers provider) err-not-found))
    )
    ;; Update provider information
    (map-set healthcare-providers
      provider
      (merge provider-data
        {
          name: name,
          contact-info: contact-info,
          last-activity: stacks-block-height
        }
      )
    )
    
    (print {action: "provider-info-updated", provider: provider})
    (ok true)
  )
)

;; Record vaccination issuance (called by NFT contract)
(define-public (record-vaccination-issued (provider principal))
  (let
    (
      (provider-data (unwrap! (map-get? healthcare-providers provider) err-not-found))
      (stats (default-to 
        {total-issued: u0, monthly-issued: u0, last-month-reset: stacks-block-height, average-rating: u0, compliance-score: u100}
        (map-get? provider-statistics provider)
      ))
    )
    ;; Only authorized providers should be able to issue
    (asserts! (get authorized provider-data) err-not-authorized)
    
    ;; Update provider statistics
    (map-set provider-statistics
      provider
      (merge stats
        {
          total-issued: (+ (get total-issued stats) u1),
          monthly-issued: (+ (get monthly-issued stats) u1)
        }
      )
    )
    
    ;; Update provider's vaccination count
    (map-set healthcare-providers
      provider
      (merge provider-data
        {
          total-vaccinations-issued: (+ (get total-vaccinations-issued provider-data) u1),
          last-activity: stacks-block-height
        }
      )
    )
    
    ;; Update system statistics
    (unwrap-panic (update-system-stats true))
    
    (ok true)
  )
)

;; Revoke provider authorization (admin function)
(define-public (revoke-provider-authorization (provider principal) (reason (string-ascii 200)))
  (let
    (
      (provider-data (unwrap! (map-get? healthcare-providers provider) err-not-found))
    )
    ;; Only contract owner can revoke authorization
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Update provider status
    (map-set healthcare-providers
      provider
      (merge provider-data
        {
          authorized: false,
          verification-level: verification-revoked
        }
      )
    )
    
    ;; Update authorized providers count
    (var-set total-authorized-providers (- (var-get total-authorized-providers) u1))
    
    (print {action: "provider-authorization-revoked", provider: provider, reason: reason})
    (ok true)
  )
)

;; ===== READ-ONLY FUNCTIONS =====

;; Check if provider is authorized
(define-read-only (is-authorized-provider (provider principal))
  (match (map-get? healthcare-providers provider)
    provider-data (get authorized provider-data)
    false
  )
)

;; Get provider information
(define-read-only (get-provider-info (provider principal))
  (map-get? healthcare-providers provider)
)

;; Get provider statistics
(define-read-only (get-provider-statistics (provider principal))
  (map-get? provider-statistics provider)
)

;; Get provider reputation score
(define-read-only (get-provider-reputation (provider principal))
  (match (map-get? healthcare-providers provider)
    provider-data (some (get reputation-score provider-data))
    none
  )
)

;; Get total number of providers
(define-read-only (get-total-providers)
  (var-get total-providers)
)

;; Get total authorized providers
(define-read-only (get-total-authorized-providers)
  (var-get total-authorized-providers)
)

;; Get verification application
(define-read-only (get-verification-application (applicant principal))
  (map-get? verification-applications applicant)
)

;; Get endorsement information
(define-read-only (get-endorsement (endorser principal) (endorsed principal))
  (map-get? provider-endorsements {endorser: endorser, endorsed: endorsed})
)

;; Get fraud report
(define-read-only (get-fraud-report (reporter principal) (reported-provider principal) (report-id uint))
  (map-get? fraud-reports {reporter: reporter, reported-provider: reported-provider, report-id: report-id})
)

;; Get system vaccination statistics
(define-read-only (get-vaccination-statistics)
  {
    total-providers: (var-get total-providers),
    total-authorized-providers: (var-get total-authorized-providers),
    total-vaccinations-issued: (var-get total-vaccinations-issued),
    reputation-threshold: (var-get system-reputation-threshold)
  }
)

;; Get provider verification level
(define-read-only (get-provider-verification-level (provider principal))
  (match (map-get? healthcare-providers provider)
    provider-data (some (get verification-level provider-data))
    none
  )
)

;; Check if provider meets requirements for a verification level
(define-read-only (check-verification-requirements (provider principal) (level (string-ascii 30)))
  (meets-verification-requirements provider level)
)

