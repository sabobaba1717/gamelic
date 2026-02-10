;; GameLic - Blockchain Licensing for Game Assets
;; A comprehensive smart contract for managing game asset licensing and royalty distribution

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ASSET-NOT-FOUND (err u101))
(define-constant ERR-ASSET-INACTIVE (err u102))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u103))
(define-constant ERR-LICENSE-NOT-FOUND (err u104))
(define-constant ERR-LICENSE-EXPIRED (err u105))
(define-constant ERR-LICENSE-NOT-TRANSFERABLE (err u106))
(define-constant ERR-INVALID-PARAMETERS (err u107))
(define-constant ERR-ASSET-ALREADY-EXISTS (err u108))
(define-constant ERR-INSUFFICIENT-BALANCE (err u109))
(define-constant ERR-TRANSFER-FAILED (err u110))
(define-constant ERR-NOT-LICENSE-OWNER (err u111))

;; Platform fee percentage (5%)
(define-constant PLATFORM-FEE-PERCENTAGE u5)
(define-constant PERCENTAGE-SCALE u100)

;; License type constants
(define-constant LICENSE-TYPE-SINGLE-USE u1)
(define-constant LICENSE-TYPE-TIME-BASED u2)
(define-constant LICENSE-TYPE-PERPETUAL u3)
(define-constant LICENSE-TYPE-REVENUE-SHARE u4)

;; Data Variables
(define-data-var asset-id-nonce uint u0)
(define-data-var license-id-nonce uint u0)
(define-data-var platform-earnings uint u0)
(define-data-var total-assets-registered uint u0)
(define-data-var total-licenses-issued uint u0)
(define-data-var total-revenue-generated uint u0)

;; Data Maps

;; Asset registry: stores all registered game assets
(define-map assets
  { asset-id: uint }
  {
    creator: principal,
    name: (string-ascii 64),
    description: (string-utf8 256),
    asset-type: (string-ascii 32),
    price: uint,
    is-active: bool,
    created-at: uint,
    total-licenses-sold: uint,
    total-revenue: uint
  }
)

;; License registry: tracks all issued licenses
(define-map licenses
  { license-id: uint }
  {
    asset-id: uint,
    licensee: principal,
    license-type: uint,
    purchase-price: uint,
    issued-at: uint,
    expires-at: (optional uint),
    is-active: bool,
    is-transferable: bool,
    revenue-share-percentage: (optional uint)
  }
)

;; Creator earnings tracking
(define-map creator-balances
  { creator: principal }
  { balance: uint }
)

;; License ownership index for quick lookups
(define-map user-licenses
  { user: principal, asset-id: uint }
  { license-id: uint, is-active: bool }
)

;; Asset metadata extensions
(define-map asset-metadata
  { asset-id: uint }
  {
    file-hash: (string-ascii 64),
    file-size: uint,
    version: (string-ascii 16),
    tags: (list 5 (string-ascii 32))
  }
)

;; License usage tracking
(define-map license-usage
  { license-id: uint }
  {
    usage-count: uint,
    last-used: (optional uint),
    usage-limit: (optional uint)
  }
)

;; Creator statistics
(define-map creator-stats
  { creator: principal }
  {
    total-assets: uint,
    total-revenue: uint,
    total-licenses-sold: uint,
    active-assets: uint
  }
)

;; Private Functions

;; Calculate platform fee from amount
(define-private (calculate-platform-fee (amount uint))
  (/ (* amount PLATFORM-FEE-PERCENTAGE) PERCENTAGE-SCALE)
)

;; Calculate creator earnings after platform fee
(define-private (calculate-creator-earnings (amount uint))
  (- amount (calculate-platform-fee amount))
)

;; Update creator balance
(define-private (update-creator-balance (creator principal) (amount uint))
  (let
    (
      (current-balance (default-to u0 (get balance (map-get? creator-balances { creator: creator }))))
    )
    (map-set creator-balances
      { creator: creator }
      { balance: (+ current-balance amount) }
    )
  )
)

;; Update creator statistics
(define-private (update-creator-stats (creator principal) (revenue uint) (new-asset bool))
  (let
    (
      (current-stats (default-to 
        { total-assets: u0, total-revenue: u0, total-licenses-sold: u0, active-assets: u0 }
        (map-get? creator-stats { creator: creator })
      ))
    )
    (map-set creator-stats
      { creator: creator }
      {
        total-assets: (if new-asset (+ (get total-assets current-stats) u1) (get total-assets current-stats)),
        total-revenue: (+ (get total-revenue current-stats) revenue),
        total-licenses-sold: (+ (get total-licenses-sold current-stats) u1),
        active-assets: (if new-asset (+ (get active-assets current-stats) u1) (get active-assets current-stats))
      }
    )
  )
)

;; Check if license is expired
(define-private (is-license-expired (expires-at (optional uint)))
  (match expires-at
    expiry (> stacks-block-height expiry)
    false
  )
)

;; Public Functions

;; Register a new game asset
(define-public (register-asset 
  (name (string-ascii 64))
  (description (string-utf8 256))
  (asset-type (string-ascii 32))
  (price uint)
  (file-hash (string-ascii 64))
  (file-size uint)
  (tags (list 5 (string-ascii 32)))
)
  (let
    (
      (new-asset-id (+ (var-get asset-id-nonce) u1))
    )
    (asserts! (> price u0) ERR-INVALID-PARAMETERS)
    (asserts! (> (len name) u0) ERR-INVALID-PARAMETERS)
    
    ;; Store asset data
    (map-set assets
      { asset-id: new-asset-id }
      {
        creator: tx-sender,
        name: name,
        description: description,
        asset-type: asset-type,
        price: price,
        is-active: true,
        created-at: stacks-block-height,
        total-licenses-sold: u0,
        total-revenue: u0
      }
    )
    
    ;; Store metadata
    (map-set asset-metadata
      { asset-id: new-asset-id }
      {
        file-hash: file-hash,
        file-size: file-size,
        version: "1.0",
        tags: tags
      }
    )
    
    ;; Update statistics
    (update-creator-stats tx-sender u0 true)
    (var-set asset-id-nonce new-asset-id)
    (var-set total-assets-registered (+ (var-get total-assets-registered) u1))
    
    (ok new-asset-id)
  )
)

;; Purchase a license for an asset
(define-public (purchase-license
  (asset-id uint)
  (license-type uint)
  (duration (optional uint))
  (revenue-share (optional uint))
)
  (let
    (
      (asset (unwrap! (map-get? assets { asset-id: asset-id }) ERR-ASSET-NOT-FOUND))
      (price (get price asset))
      (creator (get creator asset))
      (new-license-id (+ (var-get license-id-nonce) u1))
      (creator-earnings (calculate-creator-earnings price))
      (platform-fee (calculate-platform-fee price))
      (expires-at (match duration
        dur (some (+ stacks-block-height dur))
        none
      ))
      (is-transferable (is-eq license-type LICENSE-TYPE-PERPETUAL))
    )
    
    ;; Validations
    (asserts! (get is-active asset) ERR-ASSET-INACTIVE)
    (asserts! (or 
      (is-eq license-type LICENSE-TYPE-SINGLE-USE)
      (is-eq license-type LICENSE-TYPE-TIME-BASED)
      (is-eq license-type LICENSE-TYPE-PERPETUAL)
      (is-eq license-type LICENSE-TYPE-REVENUE-SHARE)
    ) ERR-INVALID-PARAMETERS)
    
    ;; Transfer payment from buyer to contract
    (try! (stx-transfer? price tx-sender (as-contract tx-sender)))
    
    ;; Create license
    (map-set licenses
      { license-id: new-license-id }
      {
        asset-id: asset-id,
        licensee: tx-sender,
        license-type: license-type,
        purchase-price: price,
        issued-at: stacks-block-height,
        expires-at: expires-at,
        is-active: true,
        is-transferable: is-transferable,
        revenue-share-percentage: revenue-share
      }
    )
    
    ;; Initialize license usage tracking
    (map-set license-usage
      { license-id: new-license-id }
      {
        usage-count: u0,
        last-used: none,
        usage-limit: (if (is-eq license-type LICENSE-TYPE-SINGLE-USE) (some u1) none)
      }
    )
    
    ;; Update user license index
    (map-set user-licenses
      { user: tx-sender, asset-id: asset-id }
      { license-id: new-license-id, is-active: true }
    )
    
    ;; Update asset statistics
    (map-set assets
      { asset-id: asset-id }
      (merge asset {
        total-licenses-sold: (+ (get total-licenses-sold asset) u1),
        total-revenue: (+ (get total-revenue asset) price)
      })
    )
    
    ;; Distribute earnings
    (update-creator-balance creator creator-earnings)
    (var-set platform-earnings (+ (var-get platform-earnings) platform-fee))
    
    ;; Update global statistics
    (update-creator-stats creator price false)
    (var-set license-id-nonce new-license-id)
    (var-set total-licenses-issued (+ (var-get total-licenses-issued) u1))
    (var-set total-revenue-generated (+ (var-get total-revenue-generated) price))
    
    (ok new-license-id)
  )
)

;; Transfer a perpetual license to another user
(define-public (transfer-license (license-id uint) (recipient principal))
  (let
    (
      (license (unwrap! (map-get? licenses { license-id: license-id }) ERR-LICENSE-NOT-FOUND))
    )
    ;; Validations
    (asserts! (is-eq (get licensee license) tx-sender) ERR-NOT-LICENSE-OWNER)
    (asserts! (get is-transferable license) ERR-LICENSE-NOT-TRANSFERABLE)
    (asserts! (get is-active license) ERR-LICENSE-EXPIRED)
    (asserts! (not (is-license-expired (get expires-at license))) ERR-LICENSE-EXPIRED)
    
    ;; Update license owner
    (map-set licenses
      { license-id: license-id }
      (merge license { licensee: recipient })
    )
    
    ;; Update user license indices
    (map-set user-licenses
      { user: tx-sender, asset-id: (get asset-id license) }
      { license-id: license-id, is-active: false }
    )
    (map-set user-licenses
      { user: recipient, asset-id: (get asset-id license) }
      { license-id: license-id, is-active: true }
    )
    
    (ok true)
  )
)

;; Withdraw accumulated earnings for creators
(define-public (withdraw-earnings (amount uint))
  (let
    (
      (balance-info (unwrap! (map-get? creator-balances { creator: tx-sender }) ERR-INSUFFICIENT-BALANCE))
      (current-balance (get balance balance-info))
    )
    (asserts! (>= current-balance amount) ERR-INSUFFICIENT-BALANCE)
    (asserts! (> amount u0) ERR-INVALID-PARAMETERS)
    
    ;; Update balance
    (map-set creator-balances
      { creator: tx-sender }
      { balance: (- current-balance amount) }
    )
    
    ;; Transfer funds
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    
    (ok amount)
  )
)

;; Update asset price (creator only)
(define-public (update-asset-price (asset-id uint) (new-price uint))
  (let
    (
      (asset (unwrap! (map-get? assets { asset-id: asset-id }) ERR-ASSET-NOT-FOUND))
    )
    (asserts! (is-eq (get creator asset) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> new-price u0) ERR-INVALID-PARAMETERS)
    
    (map-set assets
      { asset-id: asset-id }
      (merge asset { price: new-price })
    )
    
    (ok true)
  )
)

;; Deactivate an asset (creator only)
(define-public (deactivate-asset (asset-id uint))
  (let
    (
      (asset (unwrap! (map-get? assets { asset-id: asset-id }) ERR-ASSET-NOT-FOUND))
    )
    (asserts! (is-eq (get creator asset) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active asset) ERR-ASSET-INACTIVE)
    
    (map-set assets
      { asset-id: asset-id }
      (merge asset { is-active: false })
    )
    
    ;; Update creator stats
    (let
      (
        (creator-stat (unwrap! (map-get? creator-stats { creator: tx-sender }) ERR-NOT-AUTHORIZED))
      )
      (map-set creator-stats
        { creator: tx-sender }
        (merge creator-stat { active-assets: (- (get active-assets creator-stat) u1) })
      )
    )
    
    (ok true)
  )
)

;; Reactivate an asset (creator only)
(define-public (reactivate-asset (asset-id uint))
  (let
    (
      (asset (unwrap! (map-get? assets { asset-id: asset-id }) ERR-ASSET-NOT-FOUND))
    )
    (asserts! (is-eq (get creator asset) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get is-active asset)) ERR-INVALID-PARAMETERS)
    
    (map-set assets
      { asset-id: asset-id }
      (merge asset { is-active: true })
    )
    
    ;; Update creator stats
    (let
      (
        (creator-stat (unwrap! (map-get? creator-stats { creator: tx-sender }) ERR-NOT-AUTHORIZED))
      )
      (map-set creator-stats
        { creator: tx-sender }
        (merge creator-stat { active-assets: (+ (get active-assets creator-stat) u1) })
      )
    )
    
    (ok true)
  )
)

;; Record license usage
(define-public (record-usage (license-id uint))
  (let
    (
      (license (unwrap! (map-get? licenses { license-id: license-id }) ERR-LICENSE-NOT-FOUND))
      (usage (unwrap! (map-get? license-usage { license-id: license-id }) ERR-LICENSE-NOT-FOUND))
    )
    (asserts! (is-eq (get licensee license) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active license) ERR-LICENSE-EXPIRED)
    (asserts! (not (is-license-expired (get expires-at license))) ERR-LICENSE-EXPIRED)
    
    ;; Check usage limit
    (match (get usage-limit usage)
      limit (asserts! (< (get usage-count usage) limit) ERR-INVALID-PARAMETERS)
      true
    )
    
    ;; Update usage
    (map-set license-usage
      { license-id: license-id }
      {
        usage-count: (+ (get usage-count usage) u1),
        last-used: (some stacks-block-height),
        usage-limit: (get usage-limit usage)
      }
    )
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get asset details
(define-read-only (get-asset-details (asset-id uint))
  (ok (map-get? assets { asset-id: asset-id }))
)

;; Get asset metadata
(define-read-only (get-asset-metadata (asset-id uint))
  (ok (map-get? asset-metadata { asset-id: asset-id }))
)

;; Get license information
(define-read-only (get-license-info (license-id uint))
  (ok (map-get? licenses { license-id: license-id }))
)

;; Get license usage statistics
(define-read-only (get-license-usage (license-id uint))
  (ok (map-get? license-usage { license-id: license-id }))
)

;; Get creator earnings balance
(define-read-only (get-creator-earnings (creator principal))
  (ok (default-to u0 (get balance (map-get? creator-balances { creator: creator }))))
)

;; Get creator statistics
(define-read-only (get-creator-stats (creator principal))
  (ok (map-get? creator-stats { creator: creator }))
)

;; Verify if a license is active and valid
(define-read-only (verify-license-active (license-id uint))
  (match (map-get? licenses { license-id: license-id })
    license (ok (and 
      (get is-active license)
      (not (is-license-expired (get expires-at license)))
    ))
    (ok false)
  )
)

;; Get user's license for a specific asset
(define-read-only (get-user-license (user principal) (asset-id uint))
  (ok (map-get? user-licenses { user: user, asset-id: asset-id }))
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  (ok {
    total-assets: (var-get total-assets-registered),
    total-licenses: (var-get total-licenses-issued),
    total-revenue: (var-get total-revenue-generated),
    platform-earnings: (var-get platform-earnings)
  })
)

;; Get current asset ID nonce
(define-read-only (get-asset-nonce)
  (ok (var-get asset-id-nonce))
)

;; Get current license ID nonce
(define-read-only (get-license-nonce)
  (ok (var-get license-id-nonce))
)

;; Calculate fee for a given amount
(define-read-only (calculate-fees (amount uint))
  (ok {
    platform-fee: (calculate-platform-fee amount),
    creator-earnings: (calculate-creator-earnings amount),
    total: amount
  })
)

;; title: gamelic-core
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

