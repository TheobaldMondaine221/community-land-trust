;; Housing Allocation Contract
;; Fairly allocates housing opportunities within the community land trust
;; Based on need, community contribution, and waiting list management
;; Ensures long-term affordability through resale restrictions and equity sharing

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-invalid-status (err u204))
(define-constant err-insufficient-score (err u205))
(define-constant err-ineligible (err u206))
(define-constant err-waitlist-full (err u207))

;; Data Variables
(define-data-var application-id-nonce uint u0)
(define-data-var total-applications uint u0)
(define-data-var total-allocations uint u0)
(define-data-var waitlist-size uint u0)
(define-data-var max-waitlist-size uint u1000)

;; Data Maps
(define-map housing-applications
  { application-id: uint }
  {
    applicant: principal,
    household-size: uint,
    income-level: uint,
    community-contribution-score: uint,
    priority-score: uint,
    applied-at: uint,
    status: (string-ascii 20),
    notes: (string-ascii 200)
  }
)

(define-map applicant-profile
  { applicant: principal }
  {
    years-in-community: uint,
    volunteer-hours: uint,
    employment-status: (string-ascii 50),
    previous-applications: uint,
    current-application-id: uint,
    verification-status: bool
  }
)

(define-map housing-units
  { unit-id: uint }
  {
    location: (string-ascii 100),
    bedrooms: uint,
    max-income-requirement: uint,
    base-price: uint,
    current-price: uint,
    is-available: bool,
    allocated-to: (optional principal),
    allocated-at: uint,
    equity-share-percentage: uint
  }
)

(define-map waitlist-entries
  { position: uint }
  {
    applicant: principal,
    application-id: uint,
    priority-score: uint,
    added-at: uint,
    last-updated: uint
  }
)

(define-map allocation-history
  { allocation-id: uint }
  {
    unit-id: uint,
    applicant: principal,
    allocated-at: uint,
    purchase-price: uint,
    equity-share: uint,
    resale-restrictions: (string-ascii 200),
    max-resale-price: uint
  }
)

(define-map equity-tracking
  { unit-id: uint, owner: principal }
  {
    initial-investment: uint,
    equity-accumulated: uint,
    community-equity-share: uint,
    years-owned: uint,
    appreciation-limit: uint
  }
)

;; Read-only functions
(define-read-only (get-application (application-id uint))
  (map-get? housing-applications { application-id: application-id })
)

(define-read-only (get-applicant-profile (applicant principal))
  (map-get? applicant-profile { applicant: applicant })
)

(define-read-only (get-housing-unit (unit-id uint))
  (map-get? housing-units { unit-id: unit-id })
)

(define-read-only (get-waitlist-entry (position uint))
  (map-get? waitlist-entries { position: position })
)

(define-read-only (get-allocation-history (allocation-id uint))
  (map-get? allocation-history { allocation-id: allocation-id })
)

(define-read-only (get-equity-info (unit-id uint) (owner principal))
  (map-get? equity-tracking { unit-id: unit-id, owner: owner })
)

(define-read-only (get-total-applications)
  (ok (var-get total-applications))
)

(define-read-only (get-waitlist-size)
  (ok (var-get waitlist-size))
)

(define-read-only (calculate-priority-score 
    (income-level uint)
    (household-size uint)
    (community-contribution uint)
    (years-in-community uint)
  )
  (let
    (
      (income-score (if (<= income-level u50000) u40 
                    (if (<= income-level u75000) u25 u10)))
      (household-score (* household-size u5))
      (contribution-score (/ community-contribution u10))
      (residency-score (* years-in-community u3))
    )
    (ok (+ income-score household-score contribution-score residency-score))
  )
)

;; Public functions
(define-public (submit-application
    (household-size uint)
    (income-level uint)
    (employment-status (string-ascii 50))
    (notes (string-ascii 200))
  )
  (let
    (
      (new-app-id (+ (var-get application-id-nonce) u1))
      (existing-profile (get-applicant-profile tx-sender))
      (years-in-community (default-to u0 (get years-in-community existing-profile)))
      (contribution-score (default-to u0 (get volunteer-hours existing-profile)))
      (priority (unwrap! (calculate-priority-score income-level household-size contribution-score years-in-community) err-invalid-status))
    )
    (asserts! (< (var-get waitlist-size) (var-get max-waitlist-size)) err-waitlist-full)
    (asserts! (> household-size u0) err-invalid-status)
    
    (map-set housing-applications
      { application-id: new-app-id }
      {
        applicant: tx-sender,
        household-size: household-size,
        income-level: income-level,
        community-contribution-score: contribution-score,
        priority-score: priority,
        applied-at: stacks-block-height,
        status: "pending",
        notes: notes
      }
    )
    
    (map-set applicant-profile
      { applicant: tx-sender }
      {
        years-in-community: years-in-community,
        volunteer-hours: contribution-score,
        employment-status: employment-status,
        previous-applications: (+ (default-to u0 (get previous-applications existing-profile)) u1),
        current-application-id: new-app-id,
        verification-status: false
      }
    )
    
    (var-set application-id-nonce new-app-id)
    (var-set total-applications (+ (var-get total-applications) u1))
    (ok new-app-id)
  )
)

(define-public (update-community-contribution (applicant principal) (hours uint))
  (let
    (
      (profile (unwrap! (get-applicant-profile applicant) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set applicant-profile
      { applicant: applicant }
      (merge profile { volunteer-hours: (+ (get volunteer-hours profile) hours) })
    )
    (ok true)
  )
)

(define-public (verify-applicant (applicant principal))
  (let
    (
      (profile (unwrap! (get-applicant-profile applicant) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set applicant-profile
      { applicant: applicant }
      (merge profile { verification-status: true })
    )
    (ok true)
  )
)

(define-public (add-to-waitlist (application-id uint))
  (let
    (
      (application (unwrap! (get-application application-id) err-not-found))
      (profile (unwrap! (get-applicant-profile (get applicant application)) err-not-found))
      (new-position (+ (var-get waitlist-size) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get verification-status profile) err-ineligible)
    (asserts! (is-eq (get status application) "pending") err-invalid-status)
    
    (map-set waitlist-entries
      { position: new-position }
      {
        applicant: (get applicant application),
        application-id: application-id,
        priority-score: (get priority-score application),
        added-at: stacks-block-height,
        last-updated: stacks-block-height
      }
    )
    
    (map-set housing-applications
      { application-id: application-id }
      (merge application { status: "waitlisted" })
    )
    
    (var-set waitlist-size new-position)
    (ok new-position)
  )
)

(define-public (register-housing-unit
    (location (string-ascii 100))
    (bedrooms uint)
    (max-income-requirement uint)
    (base-price uint)
    (equity-share-percentage uint)
  )
  (let
    (
      (unit-id (+ (var-get total-allocations) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> bedrooms u0) err-invalid-status)
    (asserts! (<= equity-share-percentage u100) err-invalid-status)
    
    (map-set housing-units
      { unit-id: unit-id }
      {
        location: location,
        bedrooms: bedrooms,
        max-income-requirement: max-income-requirement,
        base-price: base-price,
        current-price: base-price,
        is-available: true,
        allocated-to: none,
        allocated-at: u0,
        equity-share-percentage: equity-share-percentage
      }
    )
    (ok unit-id)
  )
)

(define-public (allocate-housing
    (unit-id uint)
    (application-id uint)
    (purchase-price uint)
    (resale-restrictions (string-ascii 200))
  )
  (let
    (
      (unit (unwrap! (get-housing-unit unit-id) err-not-found))
      (application (unwrap! (get-application application-id) err-not-found))
      (allocation-id (+ (var-get total-allocations) u1))
      (max-resale (+ purchase-price (/ (* purchase-price u25) u100)))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get is-available unit) err-invalid-status)
    (asserts! (is-eq (get status application) "waitlisted") err-invalid-status)
    (asserts! (<= (get income-level application) (get max-income-requirement unit)) err-ineligible)
    
    (map-set housing-units
      { unit-id: unit-id }
      (merge unit {
        is-available: false,
        allocated-to: (some (get applicant application)),
        allocated-at: stacks-block-height,
        current-price: purchase-price
      })
    )
    
    (map-set housing-applications
      { application-id: application-id }
      (merge application { status: "allocated" })
    )
    
    (map-set allocation-history
      { allocation-id: allocation-id }
      {
        unit-id: unit-id,
        applicant: (get applicant application),
        allocated-at: stacks-block-height,
        purchase-price: purchase-price,
        equity-share: (get equity-share-percentage unit),
        resale-restrictions: resale-restrictions,
        max-resale-price: max-resale
      }
    )
    
    (map-set equity-tracking
      { unit-id: unit-id, owner: (get applicant application) }
      {
        initial-investment: purchase-price,
        equity-accumulated: u0,
        community-equity-share: (get equity-share-percentage unit),
        years-owned: u0,
        appreciation-limit: u25
      }
    )
    
    (var-set total-allocations allocation-id)
    (ok allocation-id)
  )
)

(define-public (update-equity-accumulation (unit-id uint) (owner principal) (years-owned uint))
  (let
    (
      (equity-info (unwrap! (get-equity-info unit-id owner) err-not-found))
      (annual-appreciation (/ (* (get initial-investment equity-info) (get appreciation-limit equity-info)) (* u100 u10)))
      (total-appreciation (* annual-appreciation years-owned))
      (owner-share (/ (* total-appreciation (- u100 (get community-equity-share equity-info))) u100))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set equity-tracking
      { unit-id: unit-id, owner: owner }
      (merge equity-info {
        equity-accumulated: owner-share,
        years-owned: years-owned
      })
    )
    (ok owner-share)
  )
)

(define-public (update-application-status (application-id uint) (new-status (string-ascii 20)))
  (let
    (
      (application (unwrap! (get-application application-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set housing-applications
      { application-id: application-id }
      (merge application { status: new-status })
    )
    (ok true)
  )
)

(define-public (remove-from-waitlist (position uint))
  (let
    (
      (entry (unwrap! (get-waitlist-entry position) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-delete waitlist-entries { position: position })
    (var-set waitlist-size (- (var-get waitlist-size) u1))
    (ok true)
  )
)

;; title: housing-allocation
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

