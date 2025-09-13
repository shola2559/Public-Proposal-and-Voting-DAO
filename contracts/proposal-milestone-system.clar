(define-constant ERR_MILESTONE_NOT_FOUND (err u301))
(define-constant ERR_MILESTONE_NOT_AUTHORIZED (err u302))
(define-constant ERR_MILESTONE_ALREADY_COMPLETED (err u303))
(define-constant ERR_INVALID_MILESTONE_COUNT (err u304))
(define-constant ERR_FUNDING_MISMATCH (err u305))

(define-map proposal-milestones
  { proposal-id: uint, milestone-id: uint }
  {
    description: (string-ascii 200),
    funding-amount: uint,
    deadline-blocks: uint,
    completed: bool,
    completed-at: (optional uint)
  }
)

(define-map milestone-counters
  uint
  uint
)

(define-public (create-milestone
  (proposal-id uint)
  (milestone-id uint)
  (description (string-ascii 200))
  (funding-amount uint)
  (deadline-blocks uint)
)
  (let
    (
      (proposal (unwrap! (contract-call? .Public-Proposal-and-Voting get-proposal proposal-id) ERR_MILESTONE_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get proposer proposal)) ERR_MILESTONE_NOT_AUTHORIZED)
    
    (map-set proposal-milestones
      { proposal-id: proposal-id, milestone-id: milestone-id }
      {
        description: description,
        funding-amount: funding-amount,
        deadline-blocks: (+ stacks-block-height deadline-blocks),
        completed: false,
        completed-at: none
      }
    )
    
    (map-set milestone-counters proposal-id milestone-id)
    (ok true)
  )
)

(define-public (complete-milestone (proposal-id uint) (milestone-id uint))
  (let
    (
      (proposal (unwrap! (contract-call? .Public-Proposal-and-Voting get-proposal proposal-id) ERR_MILESTONE_NOT_FOUND))
      (milestone (unwrap! (map-get? proposal-milestones { proposal-id: proposal-id, milestone-id: milestone-id }) ERR_MILESTONE_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get proposer proposal)) ERR_MILESTONE_NOT_AUTHORIZED)
    (asserts! (not (get completed milestone)) ERR_MILESTONE_ALREADY_COMPLETED)
    
    (map-set proposal-milestones
      { proposal-id: proposal-id, milestone-id: milestone-id }
      (merge milestone { 
        completed: true, 
        completed-at: (some stacks-block-height)
      })
    )
    
    (ok true)
  )
)

(define-read-only (get-milestone (proposal-id uint) (milestone-id uint))
  (map-get? proposal-milestones { proposal-id: proposal-id, milestone-id: milestone-id })
)

(define-read-only (get-milestone-count (proposal-id uint))
  (default-to u0 (map-get? milestone-counters proposal-id))
)

(define-read-only (get-proposal-milestones (proposal-id uint))
  (let
    (
      (milestone-count (default-to u0 (map-get? milestone-counters proposal-id)))
    )
    {
      count: milestone-count,
      milestone-1: (map-get? proposal-milestones { proposal-id: proposal-id, milestone-id: u1 }),
      milestone-2: (map-get? proposal-milestones { proposal-id: proposal-id, milestone-id: u2 }),
      milestone-3: (map-get? proposal-milestones { proposal-id: proposal-id, milestone-id: u3 })
    }
  )
)
