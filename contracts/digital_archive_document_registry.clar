;; title: digital_archive_document_registry
;; version: 1.0.0
;; summary: Smart contract for Digital Archive Document Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var registry-owner principal tx-sender)
(define-data-var document-counter uint u0)

(define-map documents { doc-id: uint } { title: (string-utf8 128), hash: (string-ascii 64), owner: principal, archived-at: uint, is-active: bool })

(define-map document-access { doc-id: uint, accessor: principal } { granted-at: uint, access-level: uint })

(define-map document-versions { doc-id: uint, version: uint } { hash: (string-ascii 64), created-at: uint })

(define-read-only (get-document (doc-id uint))
  (map-get? documents { doc-id: doc-id })
)

(define-read-only (get-document-access (doc-id uint) (accessor principal))
  (map-get? document-access { doc-id: doc-id, accessor: accessor })
)

(define-read-only (get-document-count)
  (ok (var-get document-counter))
)

(define-public (register-document (title (string-utf8 128)) (hash (string-ascii 64)))
  (let ((doc-id (+ (var-get document-counter) u1)))
    (begin
      (map-set documents { doc-id: doc-id } { title: title, hash: hash, owner: tx-sender, archived-at: burn-block-height, is-active: true })
      (map-set document-versions { doc-id: doc-id, version: u1 } { hash: hash, created-at: burn-block-height })
      (var-set document-counter doc-id)
      (ok doc-id)
    )
  )
)

(define-public (update-document (doc-id uint) (new-hash (string-ascii 64)))
  (let ((document (map-get? documents { doc-id: doc-id })))
    (if (is-none document)
      (err ERR-NOT-FOUND)
      (if (is-eq (get owner (unwrap-panic document)) tx-sender)
        (begin
          (map-set documents { doc-id: doc-id } (merge (unwrap-panic document) { hash: new-hash, archived-at: burn-block-height }))
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    )
  )
)

(define-public (grant-access (doc-id uint) (accessor principal) (access-level uint))
  (let ((document (map-get? documents { doc-id: doc-id })))
    (if (is-none document)
      (err ERR-NOT-FOUND)
      (if (is-eq (get owner (unwrap-panic document)) tx-sender)
        (begin
          (map-set document-access { doc-id: doc-id, accessor: accessor } { granted-at: burn-block-height, access-level: access-level })
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    )
  )
)

(define-public (revoke-access (doc-id uint) (accessor principal))
  (let ((document (map-get? documents { doc-id: doc-id })))
    (if (is-none document)
      (err ERR-NOT-FOUND)
      (if (is-eq (get owner (unwrap-panic document)) tx-sender)
        (begin
          (map-delete document-access { doc-id: doc-id, accessor: accessor })
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    )
  )
)

(define-public (deactivate-document (doc-id uint))
  (let ((document (map-get? documents { doc-id: doc-id })))
    (if (is-none document)
      (err ERR-NOT-FOUND)
      (if (is-eq (get owner (unwrap-panic document)) tx-sender)
        (begin
          (map-set documents { doc-id: doc-id } (merge (unwrap-panic document) { is-active: false }))
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    )
  )
)
