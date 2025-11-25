;; TemporalCapsule - Blockchain-based Time-locked Message Archive
;; Written in Clarity for Stacks blockchain

;; Error codes
(define-constant err-owner-only (err u100))
(define-constant err-already-accessed (err u101))
(define-constant err-not-matured (err u102))
(define-constant err-invalid-capsule (err u103))
(define-constant err-capsule-sealed (err u104))
(define-constant err-invalid-maturation-period (err u105))
(define-constant err-invalid-title-length (err u106))
(define-constant err-invalid-description-length (err u107))
(define-constant err-invalid-content-category (err u108))
(define-constant err-capsule-deactivated (err u109))
(define-constant err-self-transfer (err u110))
(define-constant err-protocol-frozen (err u111))
(define-constant err-invalid-tags (err u112))
(define-constant err-invalid-storage-hash (err u113))
(define-constant err-invalid-recipient (err u114))
(define-constant err-invalid-visibility-flag (err u115))

;; Constants
(define-constant protocol-administrator tx-sender)
(define-constant max-title-length u64)
(define-constant max-description-length u256)
(define-constant min-maturation-period u1)
(define-constant max-maturation-period u52560)
(define-constant document-category "document")
(define-constant media-category "media")
(define-constant message-category "message")

;; Data Variables
(define-data-var total-capsules uint u0)
(define-data-var randomness-nonce uint u1)
(define-data-var protocol-frozen bool false)

;; Define capsule structure
(define-map capsules uint {
    creator: principal,
    storage-hash: (string-ascii 256),
    maturation-height: uint,
    is-confidential: bool,
    is-accessed: bool,
    is-deactivated: bool,
    recipient: (optional principal),
    appreciations: uint,
    reports: uint,
    content-category: (string-ascii 8)
})

;; Define capsule metadata
(define-map capsule-metadata uint {
    title: (string-ascii 64),
    description: (string-ascii 256),
    genesis-height: uint,
    last-modified: uint,
    tags: (list 5 (string-ascii 32))
})

;; User engagement tracking
(define-map user-engagement principal {
    capsules-authored: uint,
    capsules-opened: uint,
    appreciations-expressed: uint
})

;; Capsule appreciations tracking
(define-map capsule-appreciations (tuple (capsule-id uint) (user principal)) bool)

;; Private validation functions
(define-private (is-valid-content-category (content-category (string-ascii 8)))
    (and 
        (is-some (as-max-len? content-category u8))
        (or 
            (is-eq content-category document-category)
            (is-eq content-category media-category)
            (is-eq content-category message-category)
        )))

(define-private (update-user-statistics (user principal) (action (string-ascii 8)))
    (let ((current-stats (default-to 
            { capsules-authored: u0, capsules-opened: u0, appreciations-expressed: u0 }
            (map-get? user-engagement user))))
        (if (is-eq action "create")
            (map-set user-engagement user (merge current-stats { capsules-authored: (+ (get capsules-authored current-stats) u1) }))
            (if (is-eq action "retrieve")
                (map-set user-engagement user (merge current-stats { capsules-opened: (+ (get capsules-opened current-stats) u1) }))
                (if (is-eq action "endorse")
                    (map-set user-engagement user (merge current-stats { appreciations-expressed: (+ (get appreciations-expressed current-stats) u1) }))
                    false)))))

;; Public functions

;; Protocol management
(define-public (toggle-protocol-freeze)
    (begin
        (asserts! (is-eq tx-sender protocol-administrator) err-owner-only)
        (ok (var-set protocol-frozen (not (var-get protocol-frozen))))))

;; Create a new capsule
(define-public (create-capsule 
    (storage-hash (string-ascii 256)) 
    (title (string-ascii 64))
    (description (string-ascii 256))
    (content-category (string-ascii 8))
    (maturation-period uint)
    (is-confidential bool)
    (recipient (optional principal))
    (tags (list 5 (string-ascii 32))))
    
    (begin
        (asserts! (not (var-get protocol-frozen)) err-protocol-frozen)
        
        ;; Validate all inputs inline to avoid unchecked data warnings
        (asserts! (is-some (as-max-len? title u64)) err-invalid-title-length)
        (asserts! (<= (len title) max-title-length) err-invalid-title-length)
        (asserts! (is-some (as-max-len? description u256)) err-invalid-description-length)
        (asserts! (<= (len description) max-description-length) err-invalid-description-length)
        (asserts! (is-valid-content-category content-category) err-invalid-content-category)
        (asserts! (and (>= maturation-period min-maturation-period) (<= maturation-period max-maturation-period)) err-invalid-maturation-period)
        (asserts! (is-some (as-max-len? storage-hash u256)) err-invalid-storage-hash)
        (asserts! (is-some (as-max-len? tags u5)) err-invalid-tags)
        (asserts! (or (is-eq is-confidential true) (is-eq is-confidential false)) err-invalid-visibility-flag)
        
        (let ((capsule-id (var-get total-capsules))
              (maturation-height (+ block-height maturation-period)))
            
            ;; Store capsule data
            (map-set capsules capsule-id {
                creator: tx-sender,
                storage-hash: storage-hash,
                maturation-height: maturation-height,
                is-confidential: is-confidential,
                is-accessed: false,
                is-deactivated: false,
                recipient: recipient,
                appreciations: u0,
                reports: u0,
                content-category: content-category
            })
            
            ;; Store metadata
            (map-set capsule-metadata capsule-id {
                title: title,
                description: description,
                genesis-height: block-height,
                last-modified: block-height,
                tags: tags
            })
            
            ;; Update statistics
            (update-user-statistics tx-sender "create")
            
            ;; Increment total capsules
            (var-set total-capsules (+ capsule-id u1))
            (ok capsule-id))))

;; Retrieve a capsule
(define-public (retrieve-capsule (capsule-id uint))
    (let ((capsule (unwrap! (map-get? capsules capsule-id) err-invalid-capsule)))
        (asserts! (not (var-get protocol-frozen)) err-protocol-frozen)
        (asserts! (not (get is-deactivated capsule)) err-capsule-deactivated)
        (asserts! (>= block-height (get maturation-height capsule)) err-not-matured)
        (asserts! (not (get is-accessed capsule)) err-already-accessed)
        (asserts! (or
            (is-none (get recipient capsule))
            (is-eq (some tx-sender) (get recipient capsule)))
            err-owner-only)
        
        ;; Mark as accessed and update statistics
        (map-set capsules capsule-id (merge capsule { is-accessed: true }))
        (update-user-statistics tx-sender "retrieve")
        (ok true)))

;; Express appreciation for a capsule
(define-public (appreciate-capsule (capsule-id uint))
    (let ((capsule (unwrap! (map-get? capsules capsule-id) err-invalid-capsule))
          (appreciation-key {capsule-id: capsule-id, user: tx-sender}))
        (asserts! (not (var-get protocol-frozen)) err-protocol-frozen)
        (asserts! (not (get is-deactivated capsule)) err-capsule-deactivated)
        (asserts! (>= block-height (get maturation-height capsule)) err-not-matured)
        (asserts! (is-none (map-get? capsule-appreciations appreciation-key)) err-already-accessed)
        
        ;; Update appreciations count and record user interaction
        (map-set capsules capsule-id (merge capsule { appreciations: (+ (get appreciations capsule) u1) }))
        (map-set capsule-appreciations appreciation-key true)
        (update-user-statistics tx-sender "endorse")
        (ok true)))

;; Report inappropriate content
(define-public (report-capsule (capsule-id uint))
    (let ((capsule (unwrap! (map-get? capsules capsule-id) err-invalid-capsule)))
        (asserts! (not (var-get protocol-frozen)) err-protocol-frozen)
        (asserts! (not (get is-deactivated capsule)) err-capsule-deactivated)
        
        ;; Increment report count
        (map-set capsules capsule-id (merge capsule { reports: (+ (get reports capsule) u1) }))
        (ok true)))

;; Deactivate capsule (only creator or protocol administrator)
(define-public (deactivate-capsule (capsule-id uint))
    (let ((capsule (unwrap! (map-get? capsules capsule-id) err-invalid-capsule)))
        (asserts! (or 
            (is-eq tx-sender (get creator capsule))
            (is-eq tx-sender protocol-administrator))
            err-owner-only)
        
        (map-set capsules capsule-id (merge capsule { is-deactivated: true }))
        (ok true)))

;; Get a random unopened capsule
(define-public (get-random-capsule)
    (let ((current-nonce (var-get randomness-nonce))
          (total (var-get total-capsules)))
        
        (asserts! (not (var-get protocol-frozen)) err-protocol-frozen)
        (asserts! (> total u0) err-invalid-capsule)
        
        ;; Update randomness nonce
        (var-set randomness-nonce (+ current-nonce block-height))
        
        ;; Get random capsule ID
        (let ((random-id (mod current-nonce total)))
            (ok (unwrap! (map-get? capsules random-id) err-invalid-capsule)))))

;; Read functions

;; Get capsule details if matured
(define-read-only (get-capsule-details (capsule-id uint))
    (let ((capsule (unwrap! (map-get? capsules capsule-id) err-invalid-capsule)))
        (asserts! (not (get is-deactivated capsule)) err-capsule-deactivated)
        (if (>= block-height (get maturation-height capsule))
            (ok {
                capsule: capsule,
                metadata: (unwrap! (map-get? capsule-metadata capsule-id) err-invalid-capsule)
            })
            err-not-matured)))

;; Get user engagement statistics
(define-read-only (get-user-statistics (user principal))
    (ok (default-to 
        { capsules-authored: u0, capsules-opened: u0, appreciations-expressed: u0 }
        (map-get? user-engagement user))))

;; Get total number of capsules
(define-read-only (get-total-capsules)
    (ok (var-get total-capsules)))

;; Check if capsule is appreciated by user
(define-read-only (is-capsule-appreciated-by-user (capsule-id uint) (user principal))
    (ok (is-some (map-get? capsule-appreciations {capsule-id: capsule-id, user: user}))))

;; Get capsule preview (basic info even if locked)
(define-read-only (get-capsule-preview (capsule-id uint))
    (match (map-get? capsules capsule-id)
        capsule (if (get is-deactivated capsule)
                     err-capsule-deactivated
                     (ok {
                         creator: (get creator capsule),
                         maturation-height: (get maturation-height capsule),
                         is-confidential: (get is-confidential capsule),
                         is-accessed: (get is-accessed capsule),
                         appreciations: (get appreciations capsule),
                         content-category: (get content-category capsule)
                     }))
        err-invalid-capsule))

;; Check if capsule is matured
(define-read-only (is-capsule-matured (capsule-id uint))
    (match (map-get? capsules capsule-id)
        capsule (ok (>= block-height (get maturation-height capsule)))
        err-invalid-capsule))