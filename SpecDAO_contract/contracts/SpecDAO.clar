;; title: SpecDAO
;; version: 1.0.0
;; summary: Professional voting protocol for technical specification adoption
;; description: Stake-weighted consensus mechanism for industry best practice standardization

;; traits
;;

;; token definitions
;; Define the governance token for stake-weighted voting
(define-fungible-token spec-token)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-PROPOSAL-EXPIRED (err u102))
(define-constant ERR-PROPOSAL-NOT-ACTIVE (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-INSUFFICIENT-STAKE (err u105))
(define-constant ERR-INVALID-PROPOSAL (err u106))
(define-constant ERR-PROPOSAL-STILL-ACTIVE (err u107))
(define-constant ERR-ALREADY-EXECUTED (err u108))
(define-constant ERR-QUORUM-NOT-MET (err u109))
(define-constant ERR-TRANSFER-FAILED (err u110))
(define-constant ERR-ZERO-AMOUNT (err u111))

;; Voting parameters
(define-constant VOTING-PERIOD u1440) ;; ~10 days in blocks (assuming 10 min blocks)
(define-constant QUORUM-PERCENTAGE u20) ;; 20% of total supply needed for quorum
(define-constant APPROVAL-THRESHOLD u51) ;; 51% approval needed to pass
(define-constant MIN-PROPOSAL-STAKE u1000000) ;; Minimum stake to create proposal (1 token with 6 decimals)

;; Proposal status enum
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-PASSED u2)
(define-constant STATUS-REJECTED u3)
(define-constant STATUS-EXECUTED u4)

;; data vars
(define-data-var proposal-counter uint u0)
(define-data-var total-staked uint u0)

;; data maps
;; Proposal storage
(define-map proposals
    { proposal-id: uint }
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        spec-uri: (string-ascii 256),
        category: (string-ascii 50),
        created-at: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        total-votes: uint,
        status: uint,
        executed: bool
    }
)

;; Track individual votes
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote-weight: uint, vote-for: bool }
)

;; Track staked tokens per user
(define-map staked-balances
    { staker: principal }
    { amount: uint }
)

;; Track delegate assignments
(define-map delegates
    { delegator: principal }
    { delegate: principal }
)

;; Track voting power delegated to a user
(define-map delegated-power
    { delegate: principal }
    { total-power: uint }
)

;; public functions

;; Mint governance tokens (only contract owner)
(define-public (mint (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-ZERO-AMOUNT)
        (ft-mint? spec-token amount recipient)
    )
)

;; Stake tokens to participate in governance
(define-public (stake (amount uint))
    (let
        (
            (current-stake (get-stake tx-sender))
            (new-stake (+ current-stake amount))
        )
        (asserts! (> amount u0) ERR-ZERO-AMOUNT)
        (try! (ft-transfer? spec-token amount tx-sender (as-contract tx-sender)))
        (map-set staked-balances
            { staker: tx-sender }
            { amount: new-stake }
        )
        (var-set total-staked (+ (var-get total-staked) amount))
        (ok new-stake)
    )
)

;; Unstake tokens
(define-public (unstake (amount uint))
    (let
        (
            (current-stake (get-stake tx-sender))
        )
        (asserts! (> amount u0) ERR-ZERO-AMOUNT)
        (asserts! (>= current-stake amount) ERR-INSUFFICIENT-STAKE)
        (try! (as-contract (ft-transfer? spec-token amount tx-sender tx-sender)))
        (map-set staked-balances
            { staker: tx-sender }
            { amount: (- current-stake amount) }
        )
        (var-set total-staked (- (var-get total-staked) amount))
        (ok (- current-stake amount))
    )
)

;; Delegate voting power to another address
(define-public (delegate-to (delegate principal))
    (let
        (
            (delegator-stake (get-stake tx-sender))
            (current-delegate-power (get-delegated-power delegate))
            (old-delegate (get-delegate tx-sender))
        )
        (asserts! (> delegator-stake u0) ERR-INSUFFICIENT-STAKE)
        ;; Remove power from old delegate if exists
        (match old-delegate
            old-del (map-set delegated-power
                { delegate: old-del }
                { total-power: (- (get-delegated-power old-del) delegator-stake) }
            )
            true
        )
        ;; Set new delegate
        (map-set delegates
            { delegator: tx-sender }
            { delegate: delegate }
        )
        ;; Add power to new delegate
        (map-set delegated-power
            { delegate: delegate }
            { total-power: (+ current-delegate-power delegator-stake) }
        )
        (ok true)
    )
)

;; Remove delegation
(define-public (remove-delegation)
    (let
        (
            (delegator-stake (get-stake tx-sender))
            (current-delegate (get-delegate tx-sender))
        )
        (match current-delegate
            del (begin
                (map-set delegated-power
                    { delegate: del }
                    { total-power: (- (get-delegated-power del) delegator-stake) }
                )
                (map-delete delegates { delegator: tx-sender })
                (ok true)
            )
            ERR-NOT-AUTHORIZED
        )
    )
)

;; Create a new specification proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-utf8 500))
    (spec-uri (string-ascii 256))
    (category (string-ascii 50)))
    (let
        (
            (proposer-stake (get-voting-power tx-sender))
            (proposal-id (+ (var-get proposal-counter) u1))
            (end-block (+ stacks-block-height VOTING-PERIOD))
        )
        ;; Verify proposer has minimum stake
        (asserts! (>= proposer-stake MIN-PROPOSAL-STAKE) ERR-INSUFFICIENT-STAKE)
        ;; Create proposal
        (map-set proposals
            { proposal-id: proposal-id }
            {
                proposer: tx-sender,
                title: title,
                description: description,
                spec-uri: spec-uri,
                category: category,
                created-at: stacks-block-height,
                end-block: end-block,
                votes-for: u0,
                votes-against: u0,
                total-votes: u0,
                status: STATUS-ACTIVE,
                executed: false
            }
        )
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
            (voter-power (get-voting-power tx-sender))
            (current-votes-for (get votes-for proposal))
            (current-votes-against (get votes-against proposal))
            (current-total (get total-votes proposal))
        )
        ;; Verify proposal is active
        (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)
        ;; Verify voting period hasn't ended
        (asserts! (<= stacks-block-height (get end-block proposal)) ERR-PROPOSAL-EXPIRED)
        ;; Verify voter has stake
        (asserts! (> voter-power u0) ERR-INSUFFICIENT-STAKE)
        ;; Verify hasn't already voted
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)
        ;; Record vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { vote-weight: voter-power, vote-for: vote-for }
        )
        ;; Update proposal vote counts
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal {
                votes-for: (if vote-for (+ current-votes-for voter-power) current-votes-for),
                votes-against: (if vote-for current-votes-against (+ current-votes-against voter-power)),
                total-votes: (+ current-total voter-power)
            })
        )
        (ok true)
    )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
            (total-supply (var-get total-staked))
            (quorum-needed (/ (* total-supply QUORUM-PERCENTAGE) u100))
            (total-votes (get total-votes proposal))
            (votes-for (get votes-for proposal))
            (approval-percentage (if (> total-votes u0) (/ (* votes-for u100) total-votes) u0))
        )
        ;; Verify proposal is still active
        (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)
        ;; Verify voting period has ended
        (asserts! (> stacks-block-height (get end-block proposal)) ERR-PROPOSAL-STILL-ACTIVE)
        ;; Determine outcome
        (if (and (>= total-votes quorum-needed) (>= approval-percentage APPROVAL-THRESHOLD))
            ;; Proposal passed
            (begin
                (map-set proposals
                    { proposal-id: proposal-id }
                    (merge proposal { status: STATUS-PASSED })
                )
                (ok STATUS-PASSED)
            )
            ;; Proposal rejected
            (begin
                (map-set proposals
                    { proposal-id: proposal-id }
                    (merge proposal { status: STATUS-REJECTED })
                )
                (ok STATUS-REJECTED)
            )
        )
    )
)

;; Mark proposal as executed (for off-chain tracking)
(define-public (mark-executed (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
        )
        ;; Only contract owner or proposer can mark as executed
        (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-eq tx-sender (get proposer proposal))) ERR-NOT-AUTHORIZED)
        ;; Verify proposal passed
        (asserts! (is-eq (get status proposal) STATUS-PASSED) ERR-PROPOSAL-NOT-ACTIVE)
        ;; Verify not already executed
        (asserts! (not (get executed proposal)) ERR-ALREADY-EXECUTED)
        ;; Mark as executed
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { status: STATUS-EXECUTED, executed: true })
        )
        (ok true)
    )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals { proposal-id: proposal-id })
)

;; Get vote details for a voter on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get staked balance for an address
(define-read-only (get-stake (staker principal))
    (default-to u0 (get amount (map-get? staked-balances { staker: staker })))
)

;; Get delegate for an address
(define-read-only (get-delegate (delegator principal))
    (get delegate (map-get? delegates { delegator: delegator }))
)

;; Get total delegated power for an address
(define-read-only (get-delegated-power (delegate principal))
    (default-to u0 (get total-power (map-get? delegated-power { delegate: delegate })))
)

;; Get total voting power (own stake + delegated)
(define-read-only (get-voting-power (voter principal))
    (+ (get-stake voter) (get-delegated-power voter))
)

;; Get total proposals count
(define-read-only (get-proposal-count)
    (var-get proposal-counter)
)

;; Get total staked tokens
(define-read-only (get-total-staked)
    (var-get total-staked)
)

;; Check if proposal has reached quorum
(define-read-only (has-quorum (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal (let
            (
                (total-supply (var-get total-staked))
                (quorum-needed (/ (* total-supply QUORUM-PERCENTAGE) u100))
                (total-votes (get total-votes proposal))
            )
            (>= total-votes quorum-needed)
        )
        false
    )
)

;; Get current approval percentage for a proposal
(define-read-only (get-approval-percentage (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal (let
            (
                (total-votes (get total-votes proposal))
                (votes-for (get votes-for proposal))
            )
            (if (> total-votes u0)
                (/ (* votes-for u100) total-votes)
                u0
            )
        )
        u0
    )
)

;; Check if voting period is still active
(define-read-only (is-voting-active (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal (and
            (is-eq (get status proposal) STATUS-ACTIVE)
            (<= stacks-block-height (get end-block proposal))
        )
        false
    )
)

;; Get token balance
(define-read-only (get-balance (account principal))
    (ft-get-balance spec-token account)
)

;; Get token name
(define-read-only (get-name)
    (ok "SpecDAO Governance Token")
)

;; Get token symbol
(define-read-only (get-symbol)
    (ok "SPEC")
)

;; Get token decimals
(define-read-only (get-decimals)
    (ok u6)
)

;; Get token total supply
(define-read-only (get-total-supply)
    (ok (ft-get-supply spec-token))
)

;; private functions
;;
