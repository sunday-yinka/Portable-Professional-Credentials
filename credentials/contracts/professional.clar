;; Portable Professional Credentials Smart Contract
;; A comprehensive system for managing verifiable professional credentials

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-expired (err u104))
(define-constant err-invalid-issuer (err u105))
(define-constant err-revoked (err u106))
(define-constant err-invalid-data (err u107))

;; Data Variables
(define-data-var credential-nonce uint u0)
(define-data-var platform-fee uint u1000000)

;; Data Maps
(define-map credentials
  uint
  {
    holder: principal,
    issuer: principal,
    credential-type: (string-ascii 50),
    title: (string-utf8 100),
    description: (string-utf8 500),
    issue-date: uint,
    expiry-date: uint,
    metadata-uri: (string-ascii 256),
    is-revoked: bool,
    verification-count: uint
  }
)

(define-map authorized-issuers
  principal
  {
    name: (string-utf8 100),
    approved: bool,
    credentials-issued: uint,
    registration-date: uint
  }
)

(define-map holder-credentials
  {holder: principal, index: uint}
  uint
)

(define-map holder-credential-count
  principal
  uint
)

(define-map endorsements
  {credential-id: uint, endorser: principal}
  {
    endorsement-text: (string-utf8 200),
    timestamp: uint
  }
)

(define-map credential-endorsement-count
  uint
  uint
)

(define-map verification-log
  {credential-id: uint, verifier: principal}
  uint
)

;; Private validation functions
(define-private (is-valid-string-utf8 (str (string-utf8 100)))
  (> (len str) u0)
)

(define-private (is-valid-description (desc (string-utf8 500)))
  (>= (len desc) u0)
)

(define-private (is-valid-uri (uri (string-ascii 256)))
  (>= (len uri) u0)
)

(define-private (is-valid-credential-type (ctype (string-ascii 50)))
  (>= (len ctype) u0)
)

(define-private (is-valid-endorsement (text (string-utf8 200)))
  (> (len text) u0)
)

;; Authorization Functions
(define-public (register-issuer (name (string-utf8 100)))
  (let (
    (caller tx-sender)
    (validated-name name)
  )
    (asserts! (is-valid-string-utf8 validated-name) err-invalid-data)
    (asserts! (is-none (map-get? authorized-issuers caller)) err-already-exists)
    (ok (map-set authorized-issuers caller {
      name: validated-name,
      approved: false,
      credentials-issued: u0,
      registration-date: block-height
    }))
  )
)

(define-public (approve-issuer (issuer principal))
  (let (
    (validated-issuer issuer)
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (is-eq validated-issuer contract-owner)) err-invalid-data)
    (match (map-get? authorized-issuers validated-issuer)
      issuer-data (ok (map-set authorized-issuers validated-issuer
        (merge issuer-data {approved: true})))
      err-not-found
    )
  )
)

(define-public (revoke-issuer (issuer principal))
  (let (
    (validated-issuer issuer)
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (is-eq validated-issuer contract-owner)) err-invalid-data)
    (match (map-get? authorized-issuers validated-issuer)
      issuer-data (ok (map-set authorized-issuers validated-issuer
        (merge issuer-data {approved: false})))
      err-not-found
    )
  )
)

;; Credential Management Functions
(define-public (issue-credential
    (holder principal)
    (credential-type (string-ascii 50))
    (title (string-utf8 100))
    (description (string-utf8 500))
    (expiry-date uint)
    (metadata-uri (string-ascii 256))
  )
  (let (
    (issuer tx-sender)
    (new-id (+ (var-get credential-nonce) u1))
    (validated-holder holder)
    (validated-type credential-type)
    (validated-title title)
    (validated-desc description)
    (validated-uri metadata-uri)
    (validated-expiry expiry-date)
    (holder-count (default-to u0 (map-get? holder-credential-count validated-holder)))
  )
    (asserts! (is-authorized-issuer issuer) err-invalid-issuer)
    (asserts! (> validated-expiry block-height) err-invalid-data)
    (asserts! (is-valid-string-utf8 validated-title) err-invalid-data)
    (asserts! (is-valid-description validated-desc) err-invalid-data)
    (asserts! (is-valid-uri validated-uri) err-invalid-data)
    (asserts! (is-valid-credential-type validated-type) err-invalid-data)
    (asserts! (not (is-eq validated-holder issuer)) err-invalid-data)
    
    (map-set credentials new-id {
      holder: validated-holder,
      issuer: issuer,
      credential-type: validated-type,
      title: validated-title,
      description: validated-desc,
      issue-date: block-height,
      expiry-date: validated-expiry,
      metadata-uri: validated-uri,
      is-revoked: false,
      verification-count: u0
    })
    
    (map-set holder-credentials {holder: validated-holder, index: holder-count} new-id)
    (map-set holder-credential-count validated-holder (+ holder-count u1))
    
    (match (map-get? authorized-issuers issuer)
      issuer-data (map-set authorized-issuers issuer
        (merge issuer-data {credentials-issued: (+ (get credentials-issued issuer-data) u1)}))
      false
    )
    
    (var-set credential-nonce new-id)
    (ok new-id)
  )
)

(define-public (revoke-credential (credential-id uint))
  (let (
    (validated-id credential-id)
  )
    (asserts! (> validated-id u0) err-invalid-data)
    (match (map-get? credentials validated-id)
      cred
      (begin
        (asserts! (or (is-eq tx-sender (get issuer cred)) 
                      (is-eq tx-sender contract-owner)) err-unauthorized)
        (ok (map-set credentials validated-id (merge cred {is-revoked: true})))
      )
      err-not-found
    )
  )
)

(define-public (transfer-credential (credential-id uint) (new-holder principal))
  (let (
    (validated-id credential-id)
    (validated-new-holder new-holder)
  )
    (asserts! (> validated-id u0) err-invalid-data)
    (asserts! (not (is-eq validated-new-holder tx-sender)) err-invalid-data)
    (match (map-get? credentials validated-id)
      cred
      (begin
        (asserts! (is-eq tx-sender (get holder cred)) err-unauthorized)
        (asserts! (not (get is-revoked cred)) err-revoked)
        (let (
          (new-holder-count (default-to u0 (map-get? holder-credential-count validated-new-holder)))
        )
          (map-set credentials validated-id (merge cred {holder: validated-new-holder}))
          (map-set holder-credentials {holder: validated-new-holder, index: new-holder-count} validated-id)
          (map-set holder-credential-count validated-new-holder (+ new-holder-count u1))
          (ok true)
        )
      )
      err-not-found
    )
  )
)

;; Verification Functions
(define-public (verify-credential (credential-id uint))
  (let (
    (validated-id credential-id)
  )
    (asserts! (> validated-id u0) err-invalid-data)
    (match (map-get? credentials validated-id)
      cred
      (begin
        (asserts! (not (get is-revoked cred)) err-revoked)
        (asserts! (>= (get expiry-date cred) block-height) err-expired)
        (map-set credentials validated-id 
          (merge cred {verification-count: (+ (get verification-count cred) u1)}))
        (map-set verification-log {credential-id: validated-id, verifier: tx-sender} block-height)
        (ok true)
      )
      err-not-found
    )
  )
)

;; Endorsement Functions
(define-public (endorse-credential (credential-id uint) (endorsement-text (string-utf8 200)))
  (let (
    (validated-id credential-id)
    (validated-text endorsement-text)
  )
    (asserts! (> validated-id u0) err-invalid-data)
    (asserts! (is-valid-endorsement validated-text) err-invalid-data)
    (match (map-get? credentials validated-id)
      cred
      (begin
        (asserts! (not (get is-revoked cred)) err-revoked)
        (map-set endorsements {credential-id: validated-id, endorser: tx-sender} {
          endorsement-text: validated-text,
          timestamp: block-height
        })
        (let (
          (current-count (default-to u0 (map-get? credential-endorsement-count validated-id)))
        )
          (map-set credential-endorsement-count validated-id (+ current-count u1))
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; Read-only Functions
(define-read-only (get-credential (credential-id uint))
  (map-get? credentials credential-id)
)

(define-read-only (get-issuer-info (issuer principal))
  (map-get? authorized-issuers issuer)
)

(define-read-only (get-holder-credential-at (holder principal) (index uint))
  (map-get? holder-credentials {holder: holder, index: index})
)

(define-read-only (get-holder-credential-count (holder principal))
  (default-to u0 (map-get? holder-credential-count holder))
)

(define-read-only (get-endorsement (credential-id uint) (endorser principal))
  (map-get? endorsements {credential-id: credential-id, endorser: endorser})
)

(define-read-only (get-endorsement-count (credential-id uint))
  (default-to u0 (map-get? credential-endorsement-count credential-id))
)

(define-read-only (is-credential-valid (credential-id uint))
  (match (map-get? credentials credential-id)
    cred (and 
      (not (get is-revoked cred))
      (>= (get expiry-date cred) block-height)
    )
    false
  )
)

(define-read-only (get-verification-timestamp (credential-id uint) (verifier principal))
  (map-get? verification-log {credential-id: credential-id, verifier: verifier})
)

(define-read-only (get-total-credentials)
  (var-get credential-nonce)
)

(define-read-only (get-platform-fee)
  (var-get platform-fee)
)

;; Helper Functions
(define-read-only (is-authorized-issuer (issuer principal))
  (match (map-get? authorized-issuers issuer)
    issuer-data (get approved issuer-data)
    false
  )
)

;; Administrative Functions
(define-public (update-platform-fee (new-fee uint))
  (let (
    (validated-fee new-fee)
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= validated-fee u10000000) err-invalid-data)
    (ok (var-set platform-fee validated-fee))
  )
)