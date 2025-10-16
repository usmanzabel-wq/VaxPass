;; VaxPass NFT Smart Contract
;; Immunization Pass NFTs for secure vaccination record management
;; Implements SIP-009 NFT standard with privacy and verification features

;; ===== CONSTANTS =====

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-token-exists (err u104))
(define-constant err-not-authorized-provider (err u105))
(define-constant err-privacy-restricted (err u106))
(define-constant err-already-revoked (err u107))
(define-constant err-invalid-privacy-level (err u108))

;; Privacy levels
(define-constant privacy-public "public")
(define-constant privacy-restricted "restricted")
(define-constant privacy-private "private")

;; NFT collection name and symbol
(define-constant collection-name "VaxPass Immunization Records")
(define-constant collection-symbol "VAXPASS")

;; ===== DATA VARIABLES =====

(define-data-var last-token-id uint u0)
(define-data-var total-supply uint u0)
(define-data-var base-uri (string-ascii 200) "https://vaxpass.health/metadata/")

;; ===== DATA MAPS =====

;; NFT ownership mapping
(define-map token-owner
  uint
  principal
)

;; Vaccination record data
(define-map vaccination-records
  uint
  {
    holder: principal,
    vaccine-type: (string-ascii 50),
    manufacturer: (string-ascii 100),
    batch-number: (string-ascii 30),
    administration-date: uint,
    issuing-provider: principal,
    expiry-date: (optional uint),
    booster-count: uint,
    privacy-level: (string-ascii 20),
    additional-data: (optional (string-ascii 500)),
    revoked: bool,
    verification-hash: (buff 32)
  }
)

;; NFT metadata
(define-map token-metadata
  uint
  {
    name: (string-ascii 100),
    description: (string-ascii 500),
    image: (optional (string-ascii 200)),
    external-url: (optional (string-ascii 200))
  }
)

;; Privacy access control
(define-map token-access
  {token-id: uint, accessor: principal}
  bool
)

;; Provider authorization tracking
(define-map authorized-providers
  principal
  {
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    authorized: bool,
    total-issued: uint
  }
)

;; Token approval mapping
(define-map token-approvals
  {token-id: uint, spender: principal}
  bool
)

;; Operator approval mapping
(define-map operator-approvals
  {owner: principal, operator: principal}
  bool
)

;; Vaccination statistics
(define-map vaccination-stats
  (string-ascii 50)
  uint
)

;; ===== PRIVATE FUNCTIONS =====

;; Check if caller is authorized provider
(define-private (is-authorized-provider (provider principal))
  (match (map-get? authorized-providers provider)
    provider-data (get authorized provider-data)
    false
  )
)

;; Generate verification hash
(define-private (generate-verification-hash 
    (holder principal) 
    (vaccine-type (string-ascii 50)) 
    (batch-number (string-ascii 30))
    (date uint)
  )
  (sha256 (concat 
    (concat (unwrap-panic (to-consensus-buff? holder)) (unwrap-panic (to-consensus-buff? vaccine-type)))
    (concat (unwrap-panic (to-consensus-buff? batch-number)) (unwrap-panic (to-consensus-buff? date)))
  ))
)

;; Check privacy access
(define-private (has-privacy-access (token-id uint) (accessor principal))
  (let
    (
      (record (unwrap! (map-get? vaccination-records token-id) false))
      (owner (unwrap! (map-get? token-owner token-id) false))
      (privacy-level (get privacy-level record))
    )
    (or
      ;; Owner always has access
      (is-eq accessor owner)
      ;; Issuing provider has access
      (is-eq accessor (get issuing-provider record))
      ;; Public records are accessible to all
      (is-eq privacy-level privacy-public)
      ;; Restricted records need explicit permission
      (and 
        (is-eq privacy-level privacy-restricted)
        (default-to false (map-get? token-access {token-id: token-id, accessor: accessor}))
      )
      ;; Contract owner has access for administrative purposes
      (is-eq accessor contract-owner)
    )
  )
)

;; Update vaccination statistics
(define-private (update-vaccination-stats (vaccine-type (string-ascii 50)))
  (let
    (
      (current-count (default-to u0 (map-get? vaccination-stats vaccine-type)))
    )
    (map-set vaccination-stats vaccine-type (+ current-count u1))
    (ok true)
  )
)

;; ===== PUBLIC FUNCTIONS =====

;; Authorize a healthcare provider
(define-public (authorize-provider 
    (provider principal) 
    (name (string-ascii 100)) 
    (license-number (string-ascii 50))
  )
  (begin
    ;; Only contract owner can authorize providers
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Validate inputs
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (> (len license-number) u0) err-invalid-input)
    
    ;; Register the provider
    (map-set authorized-providers
      provider
      {
        name: name,
        license-number: license-number,
        authorized: true,
        total-issued: u0
      }
    )
    
    (print {action: "provider-authorized", provider: provider, name: name})
    (ok true)
  )
)

;; Mint a new vaccination NFT
(define-public (mint-vaccination-nft
    (recipient principal)
    (vaccine-type (string-ascii 50))
    (manufacturer (string-ascii 100))
    (batch-number (string-ascii 30))
    (administration-date uint)
    (expiry-date (optional uint))
    (privacy-level (string-ascii 20))
    (additional-data (optional (string-ascii 500)))
  )
  (let
    (
      (token-id (+ (var-get last-token-id) u1))
      (provider tx-sender)
      (verification-hash (generate-verification-hash recipient vaccine-type batch-number administration-date))
    )
    ;; Check if provider is authorized
    (asserts! (is-authorized-provider provider) err-not-authorized-provider)
    
    ;; Validate inputs
    (asserts! (> (len vaccine-type) u0) err-invalid-input)
    (asserts! (> (len manufacturer) u0) err-invalid-input)
    (asserts! (> (len batch-number) u0) err-invalid-input)
    (asserts! (> administration-date u0) err-invalid-input)
    (asserts! 
      (or 
        (is-eq privacy-level privacy-public)
        (is-eq privacy-level privacy-restricted)
        (is-eq privacy-level privacy-private)
      )
      err-invalid-privacy-level
    )
    
    ;; Create vaccination record
    (map-set vaccination-records
      token-id
      {
        holder: recipient,
        vaccine-type: vaccine-type,
        manufacturer: manufacturer,
        batch-number: batch-number,
        administration-date: administration-date,
        issuing-provider: provider,
        expiry-date: expiry-date,
        booster-count: u0,
        privacy-level: privacy-level,
        additional-data: additional-data,
        revoked: false,
        verification-hash: verification-hash
      }
    )
    
    ;; Set NFT ownership
    (map-set token-owner token-id recipient)
    
    ;; Create metadata
    (map-set token-metadata
      token-id
      {
        name: "VaxPass Vaccination Record",
        description: "Digital vaccination certificate NFT",
        image: none,
        external-url: none
      }
    )
    
    ;; Update statistics
    (unwrap-panic (update-vaccination-stats vaccine-type))
    
    ;; Update provider stats
    (let
      (
        (provider-data (unwrap-panic (map-get? authorized-providers provider)))
      )
      (map-set authorized-providers
        provider
        (merge provider-data {total-issued: (+ (get total-issued provider-data) u1)})
      )
    )
    
    ;; Update counters
    (var-set last-token-id token-id)
    (var-set total-supply (+ (var-get total-supply) u1))
    
    (print {
      action: "vaccination-nft-minted",
      token-id: token-id,
      recipient: recipient,
      vaccine-type: vaccine-type,
      provider: provider
    })
    (ok token-id)
  )
)

;; Update vaccination record (for boosters)
(define-public (update-vaccination-record 
    (token-id uint) 
    (booster-date uint) 
    (additional-info (optional (string-ascii 500)))
  )
  (let
    (
      (record (unwrap! (map-get? vaccination-records token-id) err-not-found))
      (caller tx-sender)
    )
    ;; Only the issuing provider can update records
    (asserts! (is-eq caller (get issuing-provider record)) err-unauthorized)
    
    ;; Check if record is not revoked
    (asserts! (not (get revoked record)) err-already-revoked)
    
    ;; Update the record
    (map-set vaccination-records
      token-id
      (merge record
        {
          booster-count: (+ (get booster-count record) u1),
          additional-data: additional-info
        }
      )
    )
    
    (print {action: "vaccination-record-updated", token-id: token-id, booster-count: (+ (get booster-count record) u1)})
    (ok true)
  )
)

;; Set privacy level for vaccination record
(define-public (set-privacy-level (token-id uint) (new-privacy-level (string-ascii 20)))
  (let
    (
      (record (unwrap! (map-get? vaccination-records token-id) err-not-found))
      (owner (unwrap! (map-get? token-owner token-id) err-not-found))
    )
    ;; Only token owner can change privacy settings
    (asserts! (is-eq tx-sender owner) err-unauthorized)
    
    ;; Validate privacy level
    (asserts! 
      (or 
        (is-eq new-privacy-level privacy-public)
        (is-eq new-privacy-level privacy-restricted)
        (is-eq new-privacy-level privacy-private)
      )
      err-invalid-privacy-level
    )
    
    ;; Update privacy level
    (map-set vaccination-records
      token-id
      (merge record {privacy-level: new-privacy-level})
    )
    
    (print {action: "privacy-level-updated", token-id: token-id, new-privacy-level: new-privacy-level})
    (ok true)
  )
)

;; Grant access to a restricted vaccination record
(define-public (grant-access (token-id uint) (accessor principal))
  (let
    (
      (owner (unwrap! (map-get? token-owner token-id) err-not-found))
    )
    ;; Only token owner can grant access
    (asserts! (is-eq tx-sender owner) err-unauthorized)
    
    ;; Grant access
    (map-set token-access {token-id: token-id, accessor: accessor} true)
    
    (print {action: "access-granted", token-id: token-id, accessor: accessor})
    (ok true)
  )
)

;; Revoke access to a vaccination record
(define-public (revoke-access (token-id uint) (accessor principal))
  (let
    (
      (owner (unwrap! (map-get? token-owner token-id) err-not-found))
    )
    ;; Only token owner can revoke access
    (asserts! (is-eq tx-sender owner) err-unauthorized)
    
    ;; Revoke access
    (map-delete token-access {token-id: token-id, accessor: accessor})
    
    (print {action: "access-revoked", token-id: token-id, accessor: accessor})
    (ok true)
  )
)

;; Revoke a vaccination record (for fraud cases)
(define-public (revoke-vaccination-record (token-id uint) (reason (string-ascii 200)))
  (let
    (
      (record (unwrap! (map-get? vaccination-records token-id) err-not-found))
    )
    ;; Only contract owner or issuing provider can revoke
    (asserts! 
      (or 
        (is-eq tx-sender contract-owner)
        (is-eq tx-sender (get issuing-provider record))
      )
      err-unauthorized
    )
    
    ;; Mark as revoked
    (map-set vaccination-records
      token-id
      (merge record {revoked: true})
    )
    
    (print {action: "vaccination-record-revoked", token-id: token-id, reason: reason})
    (ok true)
  )
)

;; Transfer NFT (SIP-009 compliance)
(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (let
    (
      (owner (unwrap! (map-get? token-owner token-id) err-not-found))
    )
    ;; Verify ownership and authorization
    (asserts! (or (is-eq tx-sender sender) (is-eq tx-sender owner)) err-unauthorized)
    (asserts! (is-eq owner sender) err-unauthorized)
    
    ;; Transfer ownership
    (map-set token-owner token-id recipient)
    
    (print {action: "nft-transferred", token-id: token-id, from: sender, to: recipient})
    (ok true)
  )
)

;; ===== READ-ONLY FUNCTIONS =====

;; Get vaccination record (with privacy check)
(define-read-only (get-vaccination-record (token-id uint) (accessor principal))
  (let
    (
      (record (map-get? vaccination-records token-id))
    )
    (if (and (is-some record) (has-privacy-access token-id accessor))
      record
      none
    )
  )
)

;; Get NFT owner
(define-read-only (get-owner (token-id uint))
  (map-get? token-owner token-id)
)

;; Get last token ID
(define-read-only (get-last-token-id)
  (var-get last-token-id)
)

;; Get total supply
(define-read-only (get-total-supply)
  (var-get total-supply)
)

;; Get token URI
(define-read-only (get-token-uri (token-id uint))
  (some (var-get base-uri))
)

;; Check if provider is authorized
(define-read-only (is-provider-authorized (provider principal))
  (is-authorized-provider provider)
)

;; Get provider information
(define-read-only (get-provider-info (provider principal))
  (map-get? authorized-providers provider)
)

;; Verify vaccination record
(define-read-only (verify-vaccination (token-id uint) (verifier principal))
  (match (get-vaccination-record token-id verifier)
    record (some {
      valid: (not (get revoked record)),
      vaccine-type: (get vaccine-type record),
      administration-date: (get administration-date record),
      expiry-date: (get expiry-date record),
      booster-count: (get booster-count record),
      issuing-provider: (get issuing-provider record)
    })
    none
  )
)

;; Get vaccination statistics
(define-read-only (get-vaccination-stats (vaccine-type (string-ascii 50)))
  (map-get? vaccination-stats vaccine-type)
)

;; Get token metadata
(define-read-only (get-token-metadata (token-id uint))
  (map-get? token-metadata token-id)
)

;; Check access permission
(define-read-only (has-access (token-id uint) (accessor principal))
  (has-privacy-access token-id accessor)
)

;; Get collection information
(define-read-only (get-collection-info)
  {
    name: collection-name,
    symbol: collection-symbol,
    total-supply: (var-get total-supply),
    base-uri: (var-get base-uri)
  }
)

