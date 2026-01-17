;; title: EduPolicyDAO
;; version: 1.0.0
;; summary: Educational policy voting contract for institutional decision-making
;; description: Enables transparent voting on educational policy proposals through
;;              faculty-administration participation with oracle-verified outcomes

;; =========================================
;; TRAITS
;; =========================================

;; =========================================
;; CONSTANTS
;; =========================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-MEMBER (err u101))
(define-constant ERR-NOT-MEMBER (err u102))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u103))
(define-constant ERR-PROPOSAL-EXPIRED (err u104))
(define-constant ERR-ALREADY-VOTED (err u105))
(define-constant ERR-VOTING-CLOSED (err u106))
(define-constant ERR-INVALID-PROPOSAL (err u107))
(define-constant ERR-PROPOSAL-ACTIVE (err u108))
(define-constant ERR-NOT-ORACLE (err u109))
(define-constant ERR-ALREADY-EXECUTED (err u110))
(define-constant ERR-QUORUM-NOT-MET (err u111))
(define-constant ERR-INVALID-ROLE (err u112))

;; Role types
(define-constant ROLE-FACULTY u1)
(define-constant ROLE-ADMIN u2)
(define-constant ROLE-ORACLE u3)

;; Proposal status
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-PASSED u2)
(define-constant STATUS-REJECTED u3)
(define-constant STATUS-EXECUTED u4)

;; Voting parameters
(define-constant VOTING-PERIOD u144) ;; ~24 hours in blocks (assuming 10 min blocks)
(define-constant QUORUM-PERCENTAGE u30) ;; 30% minimum participation
(define-constant APPROVAL-THRESHOLD u51) ;; 51% approval needed

;; =========================================
;; DATA VARIABLES
;; =========================================

;; Contract owner/deployer
(define-data-var contract-owner principal tx-sender)

;; Proposal counter
(define-data-var proposal-count uint u0)

;; Total member counts by role
(define-data-var total-faculty uint u0)
(define-data-var total-admins uint u0)

;; =========================================
;; DATA MAPS
;; =========================================

;; Member registry: maps principal to their role and voting weight
(define-map members
    principal
    {
        role: uint,
        voting-weight: uint,
        active: bool,
        joined-at: uint
    }
)

;; Authorized oracles for verifying external data
(define-map oracles principal bool)

;; Proposal storage
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        category: (string-ascii 50),
        created-at: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        total-voters: uint,
        status: uint,
        oracle-verified: bool,
        execution-data: (optional (string-ascii 200))
    }
)

;; Vote tracking: (proposal-id, voter) -> vote details
(define-map votes
    { proposal-id: uint, voter: principal }
    {
        vote: bool,
        weight: uint,
        voted-at: uint
    }
)

;; =========================================
;; PRIVATE FUNCTIONS
;; =========================================

;; Check if caller is contract owner
(define-private (is-owner)
    (is-eq tx-sender (var-get contract-owner))
)

;; Check if principal is a registered member
(define-private (is-member (account principal))
    (match (map-get? members account)
        member (get active member)
        false
    )
)

;; Check if principal is an oracle
(define-private (is-oracle (account principal))
    (default-to false (map-get? oracles account))
)

;; Get member voting weight
(define-private (get-member-weight (account principal))
    (match (map-get? members account)
        member (get voting-weight member)
        u0
    )
)

;; Calculate total voting power
(define-private (get-total-voting-power)
    (+ (var-get total-faculty) (* (var-get total-admins) u2))
)

;; Check if quorum is met
(define-private (quorum-met (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (let (
            (total-power (get-total-voting-power))
            (participation (get total-voters proposal))
            (required-quorum (/ (* total-power QUORUM-PERCENTAGE) u100))
        )
            (>= participation required-quorum)
        )
        false
    )
)

;; =========================================
;; PUBLIC FUNCTIONS - ADMIN
;; =========================================

;; Transfer ownership
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

;; Add a new member (faculty or admin)
(define-public (add-member (account principal) (role uint))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (asserts! (or (is-eq role ROLE-FACULTY) (is-eq role ROLE-ADMIN)) ERR-INVALID-ROLE)
        (asserts! (is-none (map-get? members account)) ERR-ALREADY-MEMBER)

        ;; Set voting weight: faculty=1, admin=2
        (let ((weight (if (is-eq role ROLE-FACULTY) u1 u2)))
            (map-set members account {
                role: role,
                voting-weight: weight,
                active: true,
                joined-at: stacks-block-height
            })

            ;; Update member counts
            (if (is-eq role ROLE-FACULTY)
                (var-set total-faculty (+ (var-get total-faculty) u1))
                (var-set total-admins (+ (var-get total-admins) u1))
            )

            (ok true)
        )
    )
)

;; Remove a member
(define-public (remove-member (account principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (asserts! (is-member account) ERR-NOT-MEMBER)

        (match (map-get? members account)
            member
            (begin
                (map-set members account (merge member { active: false }))
                ;; Update member counts
                (if (is-eq (get role member) ROLE-FACULTY)
                    (var-set total-faculty (- (var-get total-faculty) u1))
                    (var-set total-admins (- (var-get total-admins) u1))
                )
                (ok true)
            )
            ERR-NOT-MEMBER
        )
    )
)

;; Register an oracle
(define-public (add-oracle (oracle-address principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (map-set oracles oracle-address true)
        (ok true)
    )
)

;; Remove an oracle
(define-public (remove-oracle (oracle-address principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (map-set oracles oracle-address false)
        (ok true)
    )
)

;; =========================================
;; PUBLIC FUNCTIONS - PROPOSALS
;; =========================================

;; Create a new policy proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (category (string-ascii 50))
)
    (begin
        (asserts! (is-member tx-sender) ERR-NOT-MEMBER)
        (asserts! (> (len title) u0) ERR-INVALID-PROPOSAL)

        (let ((proposal-id (+ (var-get proposal-count) u1)))
            (map-set proposals proposal-id {
                proposer: tx-sender,
                title: title,
                description: description,
                category: category,
                created-at: stacks-block-height,
                end-block: (+ stacks-block-height VOTING-PERIOD),
                votes-for: u0,
                votes-against: u0,
                total-voters: u0,
                status: STATUS-ACTIVE,
                oracle-verified: false,
                execution-data: none
            })

            (var-set proposal-count proposal-id)
            (ok proposal-id)
        )
    )
)

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (voter-weight (get-member-weight tx-sender))
    )
        ;; Validations
        (asserts! (is-member tx-sender) ERR-NOT-MEMBER)
        (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-VOTING-CLOSED)
        (asserts! (<= stacks-block-height (get end-block proposal)) ERR-PROPOSAL-EXPIRED)
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)

        ;; Record vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { vote: vote-for, weight: voter-weight, voted-at: stacks-block-height }
        )

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal {
                votes-for: (if vote-for
                    (+ (get votes-for proposal) voter-weight)
                    (get votes-for proposal)),
                votes-against: (if vote-for
                    (get votes-against proposal)
                    (+ (get votes-against proposal) voter-weight)),
                total-voters: (+ (get total-voters proposal) voter-weight)
            })
        )

        (ok true)
    )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
        ;; Validations
        (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-VOTING-CLOSED)
        (asserts! (> stacks-block-height (get end-block proposal)) ERR-PROPOSAL-ACTIVE)

        ;; Check quorum and determine outcome
        (let (
            (total-votes (get total-voters proposal))
            (votes-for (get votes-for proposal))
            (total-power (get-total-voting-power))
            (required-quorum (/ (* total-power QUORUM-PERCENTAGE) u100))
            (approval-rate (if (> total-votes u0)
                (/ (* votes-for u100) total-votes)
                u0))
            (new-status (if (and
                (>= total-votes required-quorum)
                (>= approval-rate APPROVAL-THRESHOLD))
                STATUS-PASSED
                STATUS-REJECTED))
        )
            (map-set proposals proposal-id
                (merge proposal { status: new-status })
            )
            (ok new-status)
        )
    )
)

;; =========================================
;; PUBLIC FUNCTIONS - ORACLE
;; =========================================

;; Oracle verification of proposal data/outcome
(define-public (oracle-verify (proposal-id uint) (execution-data (string-ascii 200)))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
        (asserts! (is-oracle tx-sender) ERR-NOT-ORACLE)
        (asserts! (is-eq (get status proposal) STATUS-PASSED) ERR-VOTING-CLOSED)

        (map-set proposals proposal-id
            (merge proposal {
                oracle-verified: true,
                execution-data: (some execution-data)
            })
        )
        (ok true)
    )
)

;; Execute a verified proposal
(define-public (execute-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status proposal) STATUS-PASSED) ERR-VOTING-CLOSED)
        (asserts! (get oracle-verified proposal) ERR-NOT-ORACLE)

        (map-set proposals proposal-id
            (merge proposal { status: STATUS-EXECUTED })
        )
        (ok true)
    )
)

;; =========================================
;; READ-ONLY FUNCTIONS
;; =========================================

;; Get contract owner
(define-read-only (get-owner)
    (var-get contract-owner)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get member details
(define-read-only (get-member (account principal))
    (map-get? members account)
)

;; Check if account is a member
(define-read-only (check-is-member (account principal))
    (is-member account)
)

;; Check if account is an oracle
(define-read-only (check-is-oracle (account principal))
    (is-oracle account)
)

;; Get vote details for a proposal and voter
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get current proposal count
(define-read-only (get-proposal-count)
    (var-get proposal-count)
)

;; Get voting statistics
(define-read-only (get-voting-stats)
    {
        total-faculty: (var-get total-faculty),
        total-admins: (var-get total-admins),
        total-voting-power: (get-total-voting-power),
        total-proposals: (var-get proposal-count)
    }
)

;; Check if proposal has met quorum
(define-read-only (check-quorum (proposal-id uint))
    (quorum-met proposal-id)
)

;; Get proposal status
(define-read-only (get-proposal-status (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (some (get status proposal))
        none
    )
)

;; Check if voting is still open for a proposal
(define-read-only (is-voting-open (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (and
            (is-eq (get status proposal) STATUS-ACTIVE)
            (<= stacks-block-height (get end-block proposal))
        )
        false
    )
)

;; Get time remaining for voting (in blocks)
(define-read-only (get-voting-time-remaining (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (let ((end-block (get end-block proposal)))
            (if (> end-block stacks-block-height)
                (some (- end-block stacks-block-height))
                (some u0)
            )
        )
        none
    )
)
