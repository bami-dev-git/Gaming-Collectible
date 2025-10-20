;; Digital Game Asset Token Contract
;; A comprehensive NFT implementation for managing unique in-game digital assets with full metadata support, 
;; flexible transfer mechanisms, granular approval controls, and batch minting capabilities for game developers

(define-non-fungible-token digital-game-asset uint)

;; Error constants
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-TOKEN-OWNER (err u101))
(define-constant ERR-TOKEN-NOT-FOUND (err u102))
(define-constant ERR-SENDER-EQUALS-RECIPIENT (err u103))
(define-constant ERR-UNAUTHORIZED-ACCESS (err u104))
(define-constant ERR-TOKEN-ALREADY-EXISTS (err u105))
(define-constant ERR-INVALID-METADATA (err u106))
(define-constant ERR-INVALID-URI (err u107))
(define-constant ERR-INVALID-RECIPIENT (err u108))
(define-constant ERR-MINT-FAILED (err u999))

;; Administrative constants
(define-constant contract-administrator tx-sender)

;; Data variables
(define-data-var current-token-supply uint u0)
(define-data-var collection-metadata-uri (optional (string-utf8 256)) none)

;; Token metadata registry
(define-map nft-metadata-registry
  uint
  {
    asset-name: (string-utf8 64),
    asset-description: (string-utf8 256),
    visual-uri: (string-utf8 256),
    rarity-tier: (string-ascii 16),
    custom-attributes: (string-utf8 1024)
  }
)

;; Single token approval tracking
(define-map single-token-approvals
  {token-identifier: uint, authorized-principal: principal}
  bool
)

;; Bulk operator approval tracking
(define-map bulk-operator-approvals
  {asset-owner: principal, delegated-operator: principal}
  bool
)

;; Individual token URI overrides
(define-map individual-token-uris
  uint
  (string-utf8 256)
)

;; Validation helpers
(define-private (validate-uri (uri (string-utf8 256)))
  (> (len uri) u0)
)

(define-private (validate-metadata (metadata {
    asset-name: (string-utf8 64), 
    asset-description: (string-utf8 256), 
    visual-uri: (string-utf8 256), 
    rarity-tier: (string-ascii 16), 
    custom-attributes: (string-utf8 1024)
  }))
  (and
    (> (len (get asset-name metadata)) u0)
    (> (len (get visual-uri metadata)) u0)
    (> (len (get rarity-tier metadata)) u0)
  )
)

(define-private (validate-recipient (recipient principal))
  ;; Ensure recipient is not the zero address equivalent
  ;; In Clarity, we check that recipient is not equal to contract address
  (not (is-eq recipient (as-contract tx-sender)))
)

;; Ownership verification helper
(define-private (verify-token-ownership (token-identifier uint) (checking-principal principal))
  (is-eq checking-principal (unwrap! (nft-get-owner? digital-game-asset token-identifier) false))
)

;; Authorization verification helper
(define-private (verify-authorization-for-token (token-identifier uint) (acting-principal principal))
  (or 
    (verify-token-ownership token-identifier acting-principal)
    (check-single-token-approval token-identifier acting-principal)
    (match (nft-get-owner? digital-game-asset token-identifier)
      asset-owner (check-operator-approval asset-owner acting-principal)
      false
    )
  )
)

;; Single token approval checker
(define-private (check-single-token-approval (token-identifier uint) (checking-principal principal))
  (default-to false (map-get? single-token-approvals {token-identifier: token-identifier, authorized-principal: checking-principal}))
)

;; Operator approval checker
(define-private (check-operator-approval (asset-owner principal) (operator-principal principal))
  (default-to false (map-get? bulk-operator-approvals {asset-owner: asset-owner, delegated-operator: operator-principal}))
)

;; Query current token supply
(define-read-only (get-current-supply)
  (var-get current-token-supply)
)

;; Query individual token URI
(define-read-only (get-individual-token-uri (token-identifier uint))
  (map-get? individual-token-uris token-identifier)
)

;; Query token owner
(define-read-only (get-token-owner (token-identifier uint))
  (nft-get-owner? digital-game-asset token-identifier)
)

;; Query token metadata
(define-read-only (get-asset-metadata (token-identifier uint))
  (map-get? nft-metadata-registry token-identifier)
)

;; Check token existence
(define-read-only (does-token-exist (token-identifier uint))
  (is-some (nft-get-owner? digital-game-asset token-identifier))
)

;; Query collection metadata URI
(define-read-only (get-collection-uri)
  (var-get collection-metadata-uri)
)

;; Verify ownership (marketplace compatibility)
(define-read-only (verify-ownership (token-identifier uint) (checking-principal principal))
  (is-eq (some checking-principal) (nft-get-owner? digital-game-asset token-identifier))
)

;; Query approved principal for specific token
(define-read-only (get-token-approved-principal (token-identifier uint))
  (map-get? single-token-approvals {token-identifier: token-identifier, authorized-principal: tx-sender})
)

;; Check operator approval status
(define-read-only (check-operator-approval-status (asset-owner principal) (operator-principal principal))
  (default-to false (map-get? bulk-operator-approvals {asset-owner: asset-owner, delegated-operator: operator-principal}))
)

;; Query total minted supply
(define-read-only (get-total-minted)
  (var-get current-token-supply)
)

;; Transfer asset between principals
(define-public (transfer-asset (token-identifier uint) (sending-principal principal) (receiving-principal principal))
  (begin
    (asserts! (not (is-eq sending-principal receiving-principal)) ERR-SENDER-EQUALS-RECIPIENT)
    (asserts! (verify-authorization-for-token token-identifier tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (map-delete single-token-approvals {token-identifier: token-identifier, authorized-principal: tx-sender})
    (nft-transfer? digital-game-asset token-identifier sending-principal receiving-principal)
  )
)

;; Marketplace-compatible transfer function
(define-public (execute-transfer (token-identifier uint) (origin-principal principal) (destination-principal principal))
  (transfer-asset token-identifier origin-principal destination-principal)
)

;; Mint new game asset
(define-public (mint-game-asset 
  (recipient-principal principal) 
  (asset-metadata {
    asset-name: (string-utf8 64), 
    asset-description: (string-utf8 256), 
    visual-uri: (string-utf8 256), 
    rarity-tier: (string-ascii 16), 
    custom-attributes: (string-utf8 1024)
  }))
  (let ((new-token-identifier (+ (var-get current-token-supply) u1)))
    (asserts! (is-eq tx-sender contract-administrator) ERR-OWNER-ONLY)
    (asserts! (validate-recipient recipient-principal) ERR-INVALID-RECIPIENT)
    (asserts! (validate-metadata asset-metadata) ERR-INVALID-METADATA)
    (unwrap! (nft-mint? digital-game-asset new-token-identifier recipient-principal) ERR-MINT-FAILED)
    (map-set nft-metadata-registry new-token-identifier asset-metadata)
    (var-set current-token-supply new-token-identifier)
    (print {
      notification-type: "asset-minted",
      token-identifier: new-token-identifier,
      recipient-principal: recipient-principal,
      asset-metadata: asset-metadata
    })
    (ok new-token-identifier)
  )
)

;; Batch mint multiple game assets
(define-public (mint-asset-batch 
  (recipient-list (list 25 principal)) 
  (metadata-list (list 25 {
    asset-name: (string-utf8 64), 
    asset-description: (string-utf8 256), 
    visual-uri: (string-utf8 256), 
    rarity-tier: (string-ascii 16), 
    custom-attributes: (string-utf8 1024)
  })))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-OWNER-ONLY)
    (asserts! (is-eq (len recipient-list) (len metadata-list)) ERR-INVALID-METADATA)
    (let ((paired-mint-data (combine-recipient-metadata-lists recipient-list metadata-list)))
      (ok (fold process-single-mint paired-mint-data u0))
    )
  )
)

;; Helper to combine recipient and metadata lists
(define-private (combine-recipient-metadata-lists 
  (recipient-list (list 25 principal)) 
  (metadata-list (list 25 {
    asset-name: (string-utf8 64), 
    asset-description: (string-utf8 256), 
    visual-uri: (string-utf8 256), 
    rarity-tier: (string-ascii 16), 
    custom-attributes: (string-utf8 1024)
  })))
  (map pair-recipient-with-metadata recipient-list metadata-list)
)

;; Helper to create recipient-metadata pair
(define-private (pair-recipient-with-metadata 
  (recipient-principal principal) 
  (asset-metadata {
    asset-name: (string-utf8 64), 
    asset-description: (string-utf8 256), 
    visual-uri: (string-utf8 256), 
    rarity-tier: (string-ascii 16), 
    custom-attributes: (string-utf8 1024)
  }))
  {recipient-principal: recipient-principal, asset-metadata: asset-metadata}
)

;; Process individual mint in batch operation
(define-private (process-single-mint 
  (mint-data {
    recipient-principal: principal, 
    asset-metadata: {
      asset-name: (string-utf8 64), 
      asset-description: (string-utf8 256), 
      visual-uri: (string-utf8 256), 
      rarity-tier: (string-ascii 16), 
      custom-attributes: (string-utf8 1024)
    }
  }) 
  (iteration-counter uint))
  (let (
    (new-token-identifier (+ (var-get current-token-supply) u1))
    (recipient-principal (get recipient-principal mint-data))
    (asset-metadata (get asset-metadata mint-data))
  )
    (unwrap-panic (nft-mint? digital-game-asset new-token-identifier recipient-principal))
    (map-set nft-metadata-registry new-token-identifier asset-metadata)
    (var-set current-token-supply new-token-identifier)
    (+ iteration-counter u1)
  )
)

;; Burn game asset
(define-public (burn-game-asset (token-identifier uint))
  (let ((asset-owner (unwrap! (nft-get-owner? digital-game-asset token-identifier) ERR-TOKEN-NOT-FOUND)))
    (asserts! (verify-authorization-for-token token-identifier tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (map-delete nft-metadata-registry token-identifier)
    (map-delete single-token-approvals {token-identifier: token-identifier, authorized-principal: tx-sender})
    (map-delete individual-token-uris token-identifier)
    (nft-burn? digital-game-asset token-identifier asset-owner)
  )
)

;; Grant approval for specific token
(define-public (grant-token-approval (token-identifier uint) (authorized-principal principal))
  (let ((asset-owner (unwrap! (nft-get-owner? digital-game-asset token-identifier) ERR-TOKEN-NOT-FOUND)))
    (asserts! (is-eq tx-sender asset-owner) ERR-NOT-TOKEN-OWNER)
    (asserts! (not (is-eq asset-owner authorized-principal)) ERR-SENDER-EQUALS-RECIPIENT)
    (map-set single-token-approvals {token-identifier: token-identifier, authorized-principal: authorized-principal} true)
    (print {notification-type: "token-approval-granted", token-identifier: token-identifier, asset-owner: asset-owner, authorized-principal: authorized-principal})
    (ok true)
  )
)

;; Set operator approval for all tokens
(define-public (configure-operator-approval (operator-principal principal) (approval-status bool))
  (begin
    (asserts! (not (is-eq tx-sender operator-principal)) ERR-SENDER-EQUALS-RECIPIENT)
    (map-set bulk-operator-approvals {asset-owner: tx-sender, delegated-operator: operator-principal} approval-status)
    (print {notification-type: "operator-approval-configured", asset-owner: tx-sender, operator-principal: operator-principal, approval-status: approval-status})
    (ok true)
  )
)

;; Update collection metadata URI
(define-public (update-collection-uri (new-uri (string-utf8 256)))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-OWNER-ONLY)
    (asserts! (validate-uri new-uri) ERR-INVALID-URI)
    (var-set collection-metadata-uri (some new-uri))
    (ok true)
  )
)

;; Update individual token URI
(define-public (update-token-uri (token-identifier uint) (new-uri (string-utf8 256)))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-OWNER-ONLY)
    (asserts! (does-token-exist token-identifier) ERR-TOKEN-NOT-FOUND)
    (asserts! (validate-uri new-uri) ERR-INVALID-URI)
    (map-set individual-token-uris token-identifier new-uri)
    (ok true)
  )
)

;; Update asset metadata
(define-public (update-asset-metadata 
  (token-identifier uint) 
  (updated-metadata {
    asset-name: (string-utf8 64), 
    asset-description: (string-utf8 256), 
    visual-uri: (string-utf8 256), 
    rarity-tier: (string-ascii 16), 
    custom-attributes: (string-utf8 1024)
  }))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-OWNER-ONLY)
    (asserts! (does-token-exist token-identifier) ERR-TOKEN-NOT-FOUND)
    (asserts! (validate-metadata updated-metadata) ERR-INVALID-METADATA)
    (map-set nft-metadata-registry token-identifier updated-metadata)
    (ok true)
  )
)