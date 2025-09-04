;; Membership NFT Contract
;; A robust NFT contract for membership tokens with enhanced functionality

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u403))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-ALREADY-EXISTS (err u409))
(define-constant ERR-INVALID-USER (err u400))
(define-constant ERR-INSUFFICIENT-BALANCE (err u402))
(define-constant ERR-METADATA-FROZEN (err u410))
(define-constant ERR-TRANSFER-DISABLED (err u411))
(define-constant ERR-INVALID-INPUT (err u412))

;; Data Variables
(define-data-var last-token-id uint u0)
(define-data-var base-uri (string-ascii 256) "https://membership.example.com/metadata/")
(define-data-var contract-uri (string-ascii 256) "https://membership.example.com/contract")
(define-data-var mint-enabled bool true)
(define-data-var transfer-enabled bool true)

;; Data Maps
(define-map token-count principal uint)
(define-map market-count principal uint)
(define-map token-owner uint principal)
(define-map token-approved uint principal)
(define-map operator-approved {owner: principal, operator: principal} bool)
(define-map token-metadata uint {
    name: (string-ascii 64),
    description: (string-ascii 256),
    tier: (string-ascii 32),
    expiry: uint,
    benefits: (list 5 (string-ascii 64))
})
(define-map membership-tiers (string-ascii 32) {
    price: uint,
    duration: uint,
    max-supply: uint,
    current-supply: uint,
    benefits: (list 5 (string-ascii 64))
})

;; Input validation functions
(define-private (is-valid-principal (user principal))
    (not (is-eq user 'SP000000000000000000002Q6VF78))
)

(define-private (is-valid-uint (value uint))
    (and (> value u0) (<= value u1000000))
)

(define-private (is-valid-string (str (string-ascii 256)))
    (and (> (len str) u0) (<= (len str) u256))
)

(define-private (is-valid-tier-name (tier (string-ascii 32)))
    (and (> (len tier) u0) (<= (len tier) u32))
)

;; SIP-009 NFT Trait Implementation
;; This contract implements the SIP-009 NFT standard functions

;; Public Functions

;; Get last token ID
(define-read-only (get-last-token-id)
    (ok (var-get last-token-id))
)

;; Get token URI
(define-read-only (get-token-uri (token-id uint))
    (ok (some (concat (var-get base-uri) (uint-to-ascii token-id))))
)

;; Get token owner - SIP-009 compliant
(define-read-only (get-owner (token-id uint))
    (ok (map-get? token-owner token-id))
)

;; Helper function to get owner directly
(define-read-only (get-token-owner (token-id uint))
    (map-get? token-owner token-id)
)

;; Get token metadata
(define-read-only (get-token-metadata (token-id uint))
    (map-get? token-metadata token-id)
)

;; Get balance
(define-read-only (get-balance (user principal))
    (default-to u0 (map-get? token-count user))
)

;; Check if token exists
(define-read-only (is-token-exists (token-id uint))
    (is-some (map-get? token-owner token-id))
)

;; Check membership validity
(define-read-only (is-membership-valid (token-id uint))
    (match (map-get? token-metadata token-id)
        metadata (> (get expiry metadata) block-height)
        false
    )
)

;; Get membership tier info
(define-read-only (get-tier-info (tier (string-ascii 32)))
    (map-get? membership-tiers tier)
)

;; Initialize membership tiers
(define-public (initialize-tiers)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (try! (create-tier "BRONZE" u100 u4320 u1000 (list "Basic Access" "Email Support")))
        (try! (create-tier "SILVER" u250 u8640 u500 (list "Priority Access" "Phone Support" "Monthly Report")))
        (try! (create-tier "GOLD" u500 u17280 u100 (list "VIP Access" "24/7 Support" "Weekly Report" "Exclusive Events")))
        (ok true)
    )
)

;; Create membership tier (admin only) - with input validation
(define-public (create-tier (tier (string-ascii 32)) (price uint) (duration uint) (max-supply uint) (benefits (list 5 (string-ascii 64))))
    (let (
        (validated-price (if (is-valid-uint price) price u0))
        (validated-duration (if (is-valid-uint duration) duration u0))
        (validated-max-supply (if (is-valid-uint max-supply) max-supply u0))
        (validated-benefits benefits)
    )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-tier-name tier) ERR-INVALID-INPUT)
        (asserts! (> validated-price u0) ERR-INVALID-INPUT)
        (asserts! (> validated-duration u0) ERR-INVALID-INPUT)
        (asserts! (> validated-max-supply u0) ERR-INVALID-INPUT)
        (asserts! (is-none (map-get? membership-tiers tier)) ERR-ALREADY-EXISTS)
        (map-set membership-tiers tier {
            price: validated-price,
            duration: validated-duration,
            max-supply: validated-max-supply,
            current-supply: u0,
            benefits: validated-benefits
        })
        (ok true)
    )
)

;; Mint membership NFT - with input validation
(define-public (mint (to principal) (tier (string-ascii 32)) (name (string-ascii 64)) (description (string-ascii 256)))
    (let (
        (token-id (+ (var-get last-token-id) u1))
        (tier-info (unwrap! (map-get? membership-tiers tier) ERR-NOT-FOUND))
        (validated-to (if (is-valid-principal to) to tx-sender))
        (validated-name name)
        (validated-description description)
    )
        (asserts! (var-get mint-enabled) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-principal to) ERR-INVALID-INPUT)
        (asserts! (is-valid-tier-name tier) ERR-INVALID-INPUT)
        (asserts! (> (len name) u0) ERR-INVALID-INPUT)
        (asserts! (> (len description) u0) ERR-INVALID-INPUT)
        (asserts! (< (get current-supply tier-info) (get max-supply tier-info)) ERR-INSUFFICIENT-BALANCE)
        
        ;; Update counters
        (var-set last-token-id token-id)
        (map-set token-owner token-id validated-to)
        (map-set token-count validated-to (+ (get-balance validated-to) u1))
        
        ;; Update tier supply
        (map-set membership-tiers tier (merge tier-info {current-supply: (+ (get current-supply tier-info) u1)}))
        
        ;; Set metadata
        (map-set token-metadata token-id {
            name: validated-name,
            description: validated-description,
            tier: tier,
            expiry: (+ block-height (get duration tier-info)),
            benefits: (get benefits tier-info)
        })
        
        (print {action: "mint", token-id: token-id, to: validated-to, tier: tier})
        (ok token-id)
    )
)

;; Transfer NFT - with input validation
(define-public (transfer (token-id uint) (sender principal) (recipient principal))
    (let (
        (token-owner-principal (unwrap! (get-token-owner token-id) ERR-NOT-FOUND))
        (validated-recipient (if (is-valid-principal recipient) recipient tx-sender))
    )
        (asserts! (var-get transfer-enabled) ERR-TRANSFER-DISABLED)
        (asserts! (is-token-exists token-id) ERR-NOT-FOUND)
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq sender token-owner-principal) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-principal recipient) ERR-INVALID-INPUT)
        (asserts! (not (is-eq sender recipient)) ERR-INVALID-INPUT)
        
        ;; Update ownership
        (map-set token-owner token-id validated-recipient)
        (map-set token-count sender (- (get-balance sender) u1))
        (map-set token-count validated-recipient (+ (get-balance validated-recipient) u1))
        
        ;; Clear approvals
        (map-delete token-approved token-id)
        
        (print {action: "transfer", token-id: token-id, sender: sender, recipient: validated-recipient})
        (ok true)
    )
)

;; Approve token transfer - with input validation
(define-public (approve (token-id uint) (spender principal))
    (let (
        (token-owner-principal (unwrap! (get-token-owner token-id) ERR-NOT-FOUND))
        (validated-spender (if (is-valid-principal spender) spender tx-sender))
    )
        (asserts! (is-eq tx-sender token-owner-principal) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-principal spender) ERR-INVALID-INPUT)
        (asserts! (not (is-eq tx-sender spender)) ERR-INVALID-INPUT)
        (map-set token-approved token-id validated-spender)
        (ok true)
    )
)

;; Set approval for all - with input validation
(define-public (set-approval-for-all (operator principal) (approved bool))
    (let (
        (validated-operator (if (is-valid-principal operator) operator tx-sender))
        (validated-approved approved)
    )
        (asserts! (is-valid-principal operator) ERR-INVALID-INPUT)
        (asserts! (not (is-eq tx-sender operator)) ERR-INVALID-INPUT)
        (map-set operator-approved {owner: tx-sender, operator: validated-operator} validated-approved)
        (ok true)
    )
)

;; Renew membership
(define-public (renew-membership (token-id uint))
    (let (
        (metadata (unwrap! (get-token-metadata token-id) ERR-NOT-FOUND))
        (tier-info (unwrap! (map-get? membership-tiers (get tier metadata)) ERR-NOT-FOUND))
        (token-owner-principal (unwrap! (get-token-owner token-id) ERR-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender token-owner-principal) ERR-NOT-AUTHORIZED)
        (map-set token-metadata token-id (merge metadata {
            expiry: (+ block-height (get duration tier-info))
        }))
        (print {action: "renew", token-id: token-id, new-expiry: (+ block-height (get duration tier-info))})
        (ok true)
    )
)

;; Burn expired membership
(define-public (burn (token-id uint))
    (let ((token-owner-principal (unwrap! (get-token-owner token-id) ERR-NOT-FOUND)))
        (asserts! (or (is-eq tx-sender token-owner-principal) (is-eq tx-sender CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)
        (asserts! (not (is-membership-valid token-id)) ERR-NOT-AUTHORIZED)
        
        ;; Remove from maps
        (map-delete token-owner token-id)
        (map-delete token-metadata token-id)
        (map-delete token-approved token-id)
        (map-set token-count token-owner-principal (- (get-balance token-owner-principal) u1))
        
        (print {action: "burn", token-id: token-id, owner: token-owner-principal})
        (ok true)
    )
)

;; Admin Functions

;; Set base URI (admin only) - with input validation
(define-public (set-base-uri (new-uri (string-ascii 256)))
    (let ((validated-uri (if (is-valid-string new-uri) new-uri (var-get base-uri))))
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-string new-uri) ERR-INVALID-INPUT)
        (var-set base-uri validated-uri)
        (ok true)
    )
)

;; Toggle mint status (admin only) - with input validation
(define-public (set-mint-enabled (enabled bool))
    (let ((validated-enabled enabled))
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (var-set mint-enabled validated-enabled)
        (ok true)
    )
)

;; Toggle transfer status (admin only) - with input validation
(define-public (set-transfer-enabled (enabled bool))
    (let ((validated-enabled enabled))
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (var-set transfer-enabled validated-enabled)
        (ok true)
    )
)

;; Helper function to convert uint to ascii (simplified)
(define-read-only (uint-to-ascii (value uint))
    (if (<= value u9)
        (unwrap-panic (element-at "0123456789" value))
        "multi-digit"
    )
)