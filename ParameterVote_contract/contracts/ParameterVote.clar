
;; title: ParameterVote
;; version: 1.0.0
;; summary: A specialized governance system for DeFi protocol configuration and fee adjustments
;; description: This contract enables decentralized governance for protocol parameters,
;;              allowing stakeholders to propose and vote on configuration changes and fee adjustments.

;; Error codes
(define-constant ERR_UNAUTHORIZED (err u1))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u2))
(define-constant ERR_ALREADY_VOTED (err u3))
(define-constant ERR_VOTING_ENDED (err u4))
(define-constant ERR_PROPOSAL_EXPIRED (err u5))
(define-constant ERR_INSUFFICIENT_THRESHOLD (err u6))
(define-constant ERR_INVALID_PARAMETER (err u7))
(define-constant ERR_PROPOSAL_ALREADY_EXECUTED (err u8))
(define-constant ERR_VOTING_PERIOD_NOT_ENDED (err u9))

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant VOTING_PERIOD u144) ;; ~1 day in blocks (assuming 10 min blocks)
(define-constant MIN_VOTING_THRESHOLD u51) ;; 51% majority required
(define-constant MAX_PROPOSALS u1000)

;; Data variables
(define-data-var proposal-counter uint u0)
(define-data-var governance-token principal .governance-token)
(define-data-var min-proposal-threshold uint u1000) ;; Minimum tokens required to create proposal

;; Parameter types enum
(define-constant PARAM_FEE_RATE u1)
(define-constant PARAM_MIN_COLLATERAL u2)
(define-constant PARAM_LIQUIDATION_THRESHOLD u3)
(define-constant PARAM_PROTOCOL_FEE u4)
(define-constant PARAM_INTEREST_RATE u5)

;; Proposal status enum
(define-constant STATUS_ACTIVE u1)
(define-constant STATUS_PASSED u2)
(define-constant STATUS_FAILED u3)
(define-constant STATUS_EXECUTED u4)

;; Data maps
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 64),
    description: (string-ascii 256),
    parameter-type: uint,
    current-value: uint,
    proposed-value: uint,
    votes-for: uint,
    votes-against: uint,
    start-block: uint,
    end-block: uint,
    status: uint,
    executed: bool
  }
)

(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, amount: uint }
)

(define-map voter-participation
  principal
  { proposals-voted: uint, last-vote-block: uint }
)

(define-map protocol-parameters
  uint
  uint
)

;; Initialize default protocol parameters
(map-set protocol-parameters PARAM_FEE_RATE u250) ;; 2.5% (basis points)
(map-set protocol-parameters PARAM_MIN_COLLATERAL u150000) ;; 150% in basis points
(map-set protocol-parameters PARAM_LIQUIDATION_THRESHOLD u120000) ;; 120% in basis points
(map-set protocol-parameters PARAM_PROTOCOL_FEE u100) ;; 1% in basis points
(map-set protocol-parameters PARAM_INTEREST_RATE u500) ;; 5% in basis points

;; Public functions

;; Create a new parameter proposal
(define-public (create-proposal
  (title (string-ascii 64))
  (description (string-ascii 256))
  (parameter-type uint)
  (proposed-value uint))
  (let (
    (proposal-id (+ (var-get proposal-counter) u1))
    (current-value (default-to u0 (map-get? protocol-parameters parameter-type)))
  )
    ;; Validate parameter type
    (asserts! (and (>= parameter-type u1) (<= parameter-type u5)) ERR_INVALID_PARAMETER)

    ;; Check if proposer has enough tokens (would need to integrate with governance token)
    ;; For now, we'll allow any principal to create proposals

    ;; Create the proposal
    (map-set proposals proposal-id {
      proposer: tx-sender,
      title: title,
      description: description,
      parameter-type: parameter-type,
      current-value: current-value,
      proposed-value: proposed-value,
      votes-for: u0,
      votes-against: u0,
      start-block: block-height,
      end-block: (+ block-height VOTING_PERIOD),
      status: STATUS_ACTIVE,
      executed: false
    })

    ;; Update proposal counter
    (var-set proposal-counter proposal-id)

    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool) (vote-amount uint))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
  )
    ;; Check if proposal exists and is active
    (asserts! (is-eq (get status proposal) STATUS_ACTIVE) ERR_VOTING_ENDED)

    ;; Check if voting period hasn't ended
    (asserts! (<= block-height (get end-block proposal)) ERR_VOTING_ENDED)

    ;; Check if user hasn't already voted
    (asserts! (is-none existing-vote) ERR_ALREADY_VOTED)

    ;; Record the vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote-for, amount: vote-amount }
    )

    ;; Update proposal vote counts
    (if vote-for
      (map-set proposals proposal-id
        (merge proposal { votes-for: (+ (get votes-for proposal) vote-amount) }))
      (map-set proposals proposal-id
        (merge proposal { votes-against: (+ (get votes-against proposal) vote-amount) }))
    )

    ;; Update voter participation
    (map-set voter-participation tx-sender {
      proposals-voted: (+ (default-to u0 (get proposals-voted (map-get? voter-participation tx-sender))) u1),
      last-vote-block: block-height
    })

    (ok true)
  )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
    (votes-for (get votes-for proposal))
  )
    ;; Check if voting period has ended
    (asserts! (> block-height (get end-block proposal)) ERR_VOTING_PERIOD_NOT_ENDED)

    ;; Check if proposal is still active
    (asserts! (is-eq (get status proposal) STATUS_ACTIVE) ERR_VOTING_ENDED)

    ;; Determine if proposal passed
    (if (and
          (> total-votes u0)
          (>= (* votes-for u100) (* total-votes MIN_VOTING_THRESHOLD)))
      ;; Proposal passed
      (map-set proposals proposal-id (merge proposal { status: STATUS_PASSED }))
      ;; Proposal failed
      (map-set proposals proposal-id (merge proposal { status: STATUS_FAILED }))
    )

    (ok true)
  )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
  )
    ;; Check if proposal passed
    (asserts! (is-eq (get status proposal) STATUS_PASSED) ERR_INSUFFICIENT_THRESHOLD)

    ;; Check if not already executed
    (asserts! (not (get executed proposal)) ERR_PROPOSAL_ALREADY_EXECUTED)

    ;; Update the protocol parameter
    (map-set protocol-parameters
      (get parameter-type proposal)
      (get proposed-value proposal))

    ;; Mark proposal as executed
    (map-set proposals proposal-id
      (merge proposal {
        status: STATUS_EXECUTED,
        executed: true
      }))

    (ok true)
  )
)

;; Admin function to update governance settings (only contract owner)
(define-public (update-min-proposal-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set min-proposal-threshold new-threshold)
    (ok true)
  )
)

;; Read-only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get current protocol parameter value
(define-read-only (get-parameter-value (parameter-type uint))
  (map-get? protocol-parameters parameter-type)
)

;; Get vote details for a specific voter and proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get voter participation stats
(define-read-only (get-voter-stats (voter principal))
  (map-get? voter-participation voter)
)

;; Get current proposal counter
(define-read-only (get-proposal-counter)
  (var-get proposal-counter)
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (and
              (is-eq (get status proposal) STATUS_ACTIVE)
              (<= block-height (get end-block proposal)))
    false
  )
)

;; Get all parameter values
(define-read-only (get-all-parameters)
  {
    fee-rate: (default-to u0 (map-get? protocol-parameters PARAM_FEE_RATE)),
    min-collateral: (default-to u0 (map-get? protocol-parameters PARAM_MIN_COLLATERAL)),
    liquidation-threshold: (default-to u0 (map-get? protocol-parameters PARAM_LIQUIDATION_THRESHOLD)),
    protocol-fee: (default-to u0 (map-get? protocol-parameters PARAM_PROTOCOL_FEE)),
    interest-rate: (default-to u0 (map-get? protocol-parameters PARAM_INTEREST_RATE))
  }
)

;; Calculate voting power (placeholder - would integrate with governance token)
(define-read-only (get-voting-power (voter principal))
  ;; This would typically query a governance token contract
  ;; For now, return a default value
  u1000
)

;; Private functions

;; Validate parameter value based on type
(define-private (is-valid-parameter-value (param-type uint) (value uint))
  (if (is-eq param-type PARAM_FEE_RATE)
    (and (>= value u0) (<= value u10000)) ;; Fee rate: 0-100%
    (if (is-eq param-type PARAM_MIN_COLLATERAL)
      (and (>= value u100000) (<= value u500000)) ;; Min collateral: 100-500%
      (if (is-eq param-type PARAM_LIQUIDATION_THRESHOLD)
        (and (>= value u100000) (<= value u200000)) ;; Liquidation threshold: 100-200%
        (if (is-eq param-type PARAM_PROTOCOL_FEE)
          (and (>= value u0) (<= value u1000)) ;; Protocol fee: 0-10%
          (if (is-eq param-type PARAM_INTEREST_RATE)
            (and (>= value u0) (<= value u5000)) ;; Interest rate: 0-50%
            false
          )
        )
      )
    )
  )
)
