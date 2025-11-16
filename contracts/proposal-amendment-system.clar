(define-constant ERR_PROPOSAL_NOT_FOUND (err u101))
(define-constant ERR_AMENDMENT_NOT_AUTHORIZED (err u200))
(define-constant ERR_AMENDMENT_WINDOW_CLOSED (err u201))
(define-constant ERR_AMENDMENT_LIMIT_REACHED (err u202))
(define-constant ERR_INVALID_AMENDMENT_DATA (err u203))

(define-constant MAX_AMENDMENTS_PER_PROPOSAL u3)
(define-constant AMENDMENT_WINDOW_BLOCKS u72)

(define-map proposal-amendments
  { proposal-id: uint, amendment-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    funding-amount: uint,
    amended-at: uint,
    reason: (string-ascii 200)
  }
)

(define-map amendment-counters
  uint
  uint
)

(define-public (amend-proposal
  (proposal-id uint)
  (new-title (string-ascii 100))
  (new-description (string-ascii 500))
  (new-funding-amount uint)
  (amendment-reason (string-ascii 200))
)
  (let
    (
      (proposal (unwrap! (contract-call? .Public-Proposal-and-Voting get-proposal proposal-id) ERR_PROPOSAL_NOT_FOUND))
      (current-block stacks-block-height)
      (proposal-start (get start-block proposal))
      (amendment-count (default-to u0 (map-get? amendment-counters proposal-id)))
      (new-amendment-id (+ amendment-count u1))
    )
    (asserts! (is-eq tx-sender (get proposer proposal)) ERR_AMENDMENT_NOT_AUTHORIZED)
    (asserts! (<= (- current-block proposal-start) AMENDMENT_WINDOW_BLOCKS) ERR_AMENDMENT_WINDOW_CLOSED)
    (asserts! (< amendment-count MAX_AMENDMENTS_PER_PROPOSAL) ERR_AMENDMENT_LIMIT_REACHED)
    (asserts! (> (len new-title) u0) ERR_INVALID_AMENDMENT_DATA)
    (asserts! (> (len new-description) u0) ERR_INVALID_AMENDMENT_DATA)
    (asserts! (> (len amendment-reason) u0) ERR_INVALID_AMENDMENT_DATA)
    
    (map-set proposal-amendments
      { proposal-id: proposal-id, amendment-id: new-amendment-id }
      {
        title: new-title,
        description: new-description,
        funding-amount: new-funding-amount,
        amended-at: current-block,
        reason: amendment-reason
      }
    )
    
    (map-set amendment-counters proposal-id new-amendment-id)
    (ok new-amendment-id)
  )
)

(define-read-only (get-proposal-amendments (proposal-id uint))
  (let
    (
      (amendment-count (default-to u0 (map-get? amendment-counters proposal-id)))
    )
    {
      count: amendment-count,
      amendment-1: (map-get? proposal-amendments { proposal-id: proposal-id, amendment-id: u1 }),
      amendment-2: (map-get? proposal-amendments { proposal-id: proposal-id, amendment-id: u2 }),
      amendment-3: (map-get? proposal-amendments { proposal-id: proposal-id, amendment-id: u3 })
    }
  )
)

(define-read-only (get-amendment-count (proposal-id uint))
  (default-to u0 (map-get? amendment-counters proposal-id))
)

(define-read-only (can-amend-proposal (proposal-id uint))
  (match (contract-call? .Public-Proposal-and-Voting get-proposal proposal-id)
    proposal (let
      (
        (current-block stacks-block-height)
        (proposal-start (get start-block proposal))
        (amendment-count (default-to u0 (map-get? amendment-counters proposal-id)))
      )
      (and
        (<= (- current-block proposal-start) AMENDMENT_WINDOW_BLOCKS)
        (< amendment-count MAX_AMENDMENTS_PER_PROPOSAL)
        (is-eq tx-sender (get proposer proposal))
      )
    )
    false
  )
)