;; Land Ownership Contract
;; Manages community land ownership and usage rights with built-in affordability mechanisms
;; Tracks land use restrictions, prevents speculative ownership, and maintains community control

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-transfer (err u104))
(define-constant err-restriction-violation (err u105))
(define-constant err-invalid-status (err u106))

;; Data Variables
(define-data-var land-id-nonce uint u0)
(define-data-var total-land-parcels uint u0)
(define-data-var community-treasury uint u0)

;; Data Maps
(define-map land-parcels
  { land-id: uint }
  {
    owner: principal,
    location: (string-ascii 100),
    size-sqm: uint,
    usage-type: (string-ascii 50),
    is-available: bool,
    restrictions: (string-ascii 200),
    registered-at: uint,
    last-transfer: uint,
    speculation-locked: bool,
    community-approved: bool
  }
)

(define-map usage-rights
  { land-id: uint, beneficiary: principal }
  {
    granted-at: uint,
    expires-at: uint,
    usage-purpose: (string-ascii 100),
    is-active: bool,
    conditions: (string-ascii 200)
  }
)

(define-map land-restrictions
  { land-id: uint }
  {
    max-resale-price: uint,
    min-holding-period: uint,
    approved-uses: (list 5 (string-ascii 50)),
    requires-community-approval: bool,
    transfer-count: uint
  }
)

(define-map community-votes
  { land-id: uint, voter: principal }
  {
    vote: bool,
    voted-at: uint,
    reason: (string-ascii 100)
  }
)

(define-map land-vote-counts
  { land-id: uint }
  {
    yes-votes: uint,
    no-votes: uint,
    total-voters: uint,
    voting-deadline: uint
  }
)

;; Read-only functions
(define-read-only (get-land-parcel (land-id uint))
  (map-get? land-parcels { land-id: land-id })
)

(define-read-only (get-usage-rights (land-id uint) (beneficiary principal))
  (map-get? usage-rights { land-id: land-id, beneficiary: beneficiary })
)

(define-read-only (get-land-restrictions (land-id uint))
  (map-get? land-restrictions { land-id: land-id })
)

(define-read-only (get-total-parcels)
  (ok (var-get total-land-parcels))
)

(define-read-only (get-community-treasury)
  (ok (var-get community-treasury))
)

(define-read-only (is-speculation-locked (land-id uint))
  (match (get-land-parcel land-id)
    parcel (ok (get speculation-locked parcel))
    err-not-found
  )
)

(define-read-only (get-vote-count (land-id uint))
  (map-get? land-vote-counts { land-id: land-id })
)

(define-read-only (has-voted (land-id uint) (voter principal))
  (is-some (map-get? community-votes { land-id: land-id, voter: voter }))
)

;; Public functions
(define-public (register-land-parcel 
    (location (string-ascii 100))
    (size-sqm uint)
    (usage-type (string-ascii 50))
    (restrictions (string-ascii 200))
  )
  (let
    (
      (new-land-id (+ (var-get land-id-nonce) u1))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> size-sqm u0) err-invalid-status)
    
    (map-set land-parcels
      { land-id: new-land-id }
      {
        owner: contract-owner,
        location: location,
        size-sqm: size-sqm,
        usage-type: usage-type,
        is-available: true,
        restrictions: restrictions,
        registered-at: current-block,
        last-transfer: current-block,
        speculation-locked: true,
        community-approved: false
      }
    )
    
    (map-set land-restrictions
      { land-id: new-land-id }
      {
        max-resale-price: u0,
        min-holding-period: u52560,
        approved-uses: (list usage-type),
        requires-community-approval: true,
        transfer-count: u0
      }
    )
    
    (var-set land-id-nonce new-land-id)
    (var-set total-land-parcels (+ (var-get total-land-parcels) u1))
    (ok new-land-id)
  )
)

(define-public (grant-usage-rights
    (land-id uint)
    (beneficiary principal)
    (duration uint)
    (usage-purpose (string-ascii 100))
    (conditions (string-ascii 200))
  )
  (let
    (
      (parcel (unwrap! (get-land-parcel land-id) err-not-found))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get owner parcel) tx-sender) err-unauthorized)
    (asserts! (get is-available parcel) err-invalid-status)
    
    (map-set usage-rights
      { land-id: land-id, beneficiary: beneficiary }
      {
        granted-at: current-block,
        expires-at: (+ current-block duration),
        usage-purpose: usage-purpose,
        is-active: true,
        conditions: conditions
      }
    )
    (ok true)
  )
)

(define-public (revoke-usage-rights (land-id uint) (beneficiary principal))
  (let
    (
      (parcel (unwrap! (get-land-parcel land-id) err-not-found))
      (rights (unwrap! (get-usage-rights land-id beneficiary) err-not-found))
    )
    (asserts! (is-eq (get owner parcel) tx-sender) err-unauthorized)
    
    (map-set usage-rights
      { land-id: land-id, beneficiary: beneficiary }
      (merge rights { is-active: false })
    )
    (ok true)
  )
)

(define-public (vote-on-land-use (land-id uint) (approve bool) (reason (string-ascii 100)))
  (let
    (
      (parcel (unwrap! (get-land-parcel land-id) err-not-found))
      (current-votes (default-to 
        { yes-votes: u0, no-votes: u0, total-voters: u0, voting-deadline: (+ stacks-block-height u1440) }
        (get-vote-count land-id)
      ))
    )
    (asserts! (not (has-voted land-id tx-sender)) err-already-exists)
    (asserts! (< stacks-block-height (get voting-deadline current-votes)) err-invalid-status)
    
    (map-set community-votes
      { land-id: land-id, voter: tx-sender }
      {
        vote: approve,
        voted-at: stacks-block-height,
        reason: reason
      }
    )
    
    (map-set land-vote-counts
      { land-id: land-id }
      {
        yes-votes: (if approve (+ (get yes-votes current-votes) u1) (get yes-votes current-votes)),
        no-votes: (if approve (get no-votes current-votes) (+ (get no-votes current-votes) u1)),
        total-voters: (+ (get total-voters current-votes) u1),
        voting-deadline: (get voting-deadline current-votes)
      }
    )
    (ok true)
  )
)

(define-public (finalize-community-vote (land-id uint))
  (let
    (
      (parcel (unwrap! (get-land-parcel land-id) err-not-found))
      (votes (unwrap! (get-vote-count land-id) err-not-found))
      (approval-threshold (/ (* (get total-voters votes) u66) u100))
    )
    (asserts! (>= stacks-block-height (get voting-deadline votes)) err-invalid-status)
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set land-parcels
      { land-id: land-id }
      (merge parcel { community-approved: (>= (get yes-votes votes) approval-threshold) })
    )
    (ok (>= (get yes-votes votes) approval-threshold))
  )
)

(define-public (update-land-status (land-id uint) (is-available bool))
  (let
    (
      (parcel (unwrap! (get-land-parcel land-id) err-not-found))
    )
    (asserts! (is-eq (get owner parcel) tx-sender) err-unauthorized)
    
    (map-set land-parcels
      { land-id: land-id }
      (merge parcel { is-available: is-available })
    )
    (ok true)
  )
)

(define-public (transfer-land-ownership (land-id uint) (new-owner principal))
  (let
    (
      (parcel (unwrap! (get-land-parcel land-id) err-not-found))
      (restrictions (unwrap! (get-land-restrictions land-id) err-not-found))
    )
    (asserts! (is-eq (get owner parcel) tx-sender) err-unauthorized)
    (asserts! (not (get speculation-locked parcel)) err-restriction-violation)
    (asserts! 
      (or 
        (not (get requires-community-approval restrictions))
        (get community-approved parcel)
      )
      err-restriction-violation
    )
    (asserts! 
      (>= (- stacks-block-height (get last-transfer parcel)) (get min-holding-period restrictions))
      err-invalid-transfer
    )
    
    (map-set land-parcels
      { land-id: land-id }
      (merge parcel { 
        owner: new-owner, 
        last-transfer: stacks-block-height,
        community-approved: false
      })
    )
    
    (map-set land-restrictions
      { land-id: land-id }
      (merge restrictions { transfer-count: (+ (get transfer-count restrictions) u1) })
    )
    (ok true)
  )
)

(define-public (unlock-speculation-lock (land-id uint))
  (let
    (
      (parcel (unwrap! (get-land-parcel land-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set land-parcels
      { land-id: land-id }
      (merge parcel { speculation-locked: false })
    )
    (ok true)
  )
)

;; title: land-ownership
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

