(define-constant ERR_NOT_AUTHORIZED (err u500))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u501))
(define-constant ERR_INSUFFICIENT_POWER (err u502))
(define-constant ERR_ALREADY_ESCROWED (err u503))
(define-constant ERR_VOTING_ENDED (err u504))
(define-constant ERR_ESCROW_LOCKED (err u505))
(define-constant ERR_NO_ESCROW (err u506))

(define-constant ESCROW_MULTIPLIER u150)
(define-constant MULTIPLIER_BASE u100)

(define-map vote-escrow
  { proposal-id: uint, voter: principal }
  {
    original-power: uint,
    boosted-power: uint,
    locked-at: uint,
    unlock-block: uint,
    released: bool
  }
)

(define-map proposal-escrow-totals
  uint
  {
    total-escrowed: uint,
    total-boosted: uint,
    participant-count: uint
  }
)

(define-public (escrow-voting-power (proposal-id uint) (amount uint))
  (let
    (
      (proposal (unwrap! (contract-call? .Public-Proposal-and-Voting get-proposal proposal-id) ERR_PROPOSAL_NOT_FOUND))
      (voter-power (contract-call? .Public-Proposal-and-Voting get-voting-power tx-sender))
      (current-block stacks-block-height)
      (unlock-block (get end-block proposal))
      (boosted-amount (/ (* amount ESCROW_MULTIPLIER) MULTIPLIER_BASE))
      (existing-escrow (map-get? vote-escrow { proposal-id: proposal-id, voter: tx-sender }))
      (escrow-totals (default-to { total-escrowed: u0, total-boosted: u0, participant-count: u0 } 
                                  (map-get? proposal-escrow-totals proposal-id)))
    )
    (asserts! (>= voter-power amount) ERR_INSUFFICIENT_POWER)
    (asserts! (<= current-block unlock-block) ERR_VOTING_ENDED)
    (asserts! (is-none existing-escrow) ERR_ALREADY_ESCROWED)
    (asserts! (> amount u0) ERR_INSUFFICIENT_POWER)
    
    (map-set vote-escrow
      { proposal-id: proposal-id, voter: tx-sender }
      {
        original-power: amount,
        boosted-power: boosted-amount,
        locked-at: current-block,
        unlock-block: unlock-block,
        released: false
      }
    )
    
    (map-set proposal-escrow-totals proposal-id {
      total-escrowed: (+ (get total-escrowed escrow-totals) amount),
      total-boosted: (+ (get total-boosted escrow-totals) boosted-amount),
      participant-count: (+ (get participant-count escrow-totals) u1)
    })
    
    (ok boosted-amount)
  )
)

(define-public (release-escrow (proposal-id uint))
  (let
    (
      (escrow-info (unwrap! (map-get? vote-escrow { proposal-id: proposal-id, voter: tx-sender }) ERR_NO_ESCROW))
      (current-block stacks-block-height)
    )
    (asserts! (> current-block (get unlock-block escrow-info)) ERR_ESCROW_LOCKED)
    (asserts! (not (get released escrow-info)) ERR_NOT_AUTHORIZED)
    
    (map-set vote-escrow
      { proposal-id: proposal-id, voter: tx-sender }
      (merge escrow-info { released: true })
    )
    
    (ok (get original-power escrow-info))
  )
)

(define-read-only (get-escrow-info (proposal-id uint) (voter principal))
  (map-get? vote-escrow { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-boosted-power (proposal-id uint) (voter principal))
  (match (map-get? vote-escrow { proposal-id: proposal-id, voter: voter })
    escrow-data (get boosted-power escrow-data)
    u0
  )
)

(define-read-only (get-proposal-escrow-stats (proposal-id uint))
  (default-to { total-escrowed: u0, total-boosted: u0, participant-count: u0 }
              (map-get? proposal-escrow-totals proposal-id))
)

(define-read-only (can-release-escrow (proposal-id uint) (voter principal))
  (match (map-get? vote-escrow { proposal-id: proposal-id, voter: voter })
    escrow-data (and
      (> stacks-block-height (get unlock-block escrow-data))
      (not (get released escrow-data))
    )
    false
  )
)
