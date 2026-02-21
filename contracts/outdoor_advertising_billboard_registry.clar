;; title: outdoor_advertising_billboard_registry
;; version: 1.0.0
;; summary: Smart contract for Outdoor Advertising Billboard Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var next-billboard-id uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map billboards
  { billboard-id: uint }
  {
    owner: principal,
    location: (string-ascii 256),
    dimensions-width: uint,
    dimensions-height: uint,
    rental-price: uint,
    is-available: bool,
    created-at: uint,
    advertiser: (optional principal)
  }
)

(define-map billboard-leases
  { lease-id: uint }
  {
    billboard-id: uint,
    advertiser: principal,
    lease-start: uint,
    lease-end: uint,
    rental-amount: uint,
    is-active: bool
  }
)

(define-data-var next-lease-id uint u0)

(define-public (register-billboard (location (string-ascii 256)) (width uint) (height uint) (price uint))
  (let
    (
      (billboard-id (var-get next-billboard-id))
    )
    (if (or (is-eq width u0) (is-eq height u0) (is-eq price u0))
      (err ERR-INVALID-INPUT)
      (begin
        (map-set billboards
          { billboard-id: billboard-id }
          {
            owner: tx-sender,
            location: location,
            dimensions-width: width,
            dimensions-height: height,
            rental-price: price,
            is-available: true,
            created-at: burn-block-height,
            advertiser: none
          }
        )
        (var-set next-billboard-id (+ billboard-id u1))
        (ok billboard-id)
      )
    )
  )
)

(define-public (lease-billboard (billboard-id uint) (months uint))
  (let
    (
      (billboard (map-get? billboards { billboard-id: billboard-id }))
      (lease-id (var-get next-lease-id))
    )
    (match billboard
      billboard-data
      (if (and (get is-available billboard-data) (> months u0))
        (let
          (
            (lease-end (+ burn-block-height (* months u2628)))
          )
          (map-set billboard-leases
            { lease-id: lease-id }
            {
              billboard-id: billboard-id,
              advertiser: tx-sender,
              lease-start: burn-block-height,
              lease-end: lease-end,
              rental-amount: (* (get rental-price billboard-data) months),
              is-active: true
            }
          )
          (map-set billboards
            { billboard-id: billboard-id }
            (merge billboard-data { is-available: false, advertiser: (some tx-sender) })
          )
          (var-set next-lease-id (+ lease-id u1))
          (ok lease-id)
        )
        (err ERR-INVALID-INPUT)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (end-lease (lease-id uint))
  (let
    (
      (lease (map-get? billboard-leases { lease-id: lease-id }))
    )
    (match lease
      lease-data
      (if (get is-active lease-data)
        (let
          (
            (billboard (map-get? billboards { billboard-id: (get billboard-id lease-data) }))
          )
          (match billboard
            billboard-data
            (if (is-eq tx-sender (get owner billboard-data))
              (begin
                (map-set billboard-leases
                  { lease-id: lease-id }
                  (merge lease-data { is-active: false })
                )
                (map-set billboards
                  { billboard-id: (get billboard-id lease-data) }
                  (merge billboard-data { is-available: true, advertiser: none })
                )
                (ok true)
              )
              (err ERR-UNAUTHORIZED)
            )
            (err ERR-NOT-FOUND)
          )
        )
        (err ERR-INVALID-INPUT)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (update-rental-price (billboard-id uint) (new-price uint))
  (let
    (
      (billboard (map-get? billboards { billboard-id: billboard-id }))
    )
    (match billboard
      billboard-data
      (if (is-eq tx-sender (get owner billboard-data))
        (begin
          (map-set billboards
            { billboard-id: billboard-id }
            (merge billboard-data { rental-price: new-price })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-billboard (billboard-id uint))
  (map-get? billboards { billboard-id: billboard-id })
)

(define-read-only (get-billboard-lease (lease-id uint))
  (map-get? billboard-leases { lease-id: lease-id })
)

(define-read-only (get-total-billboards)
  (var-get next-billboard-id)
)
