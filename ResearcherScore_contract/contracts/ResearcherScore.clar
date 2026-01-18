;; title: ResearcherScore
;; version: 1.0.0
;; summary: Security researcher reputation tracking system
;; description: Tracks vulnerability finding accuracy, responsible disclosure compliance,
;;              and bounty quality with multi-judge verification for security researchers.

;; ========================================
;; Constants
;; ========================================

;; Contract owner
(define-constant CONTRACT_OWNER tx-sender)

;; Error codes
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_PARAMS (err u103))
(define-constant ERR_ALREADY_JUDGED (err u104))
(define-constant ERR_NOT_JUDGE (err u105))
(define-constant ERR_INSUFFICIENT_VOTES (err u106))
(define-constant ERR_SELF_JUDGE (err u107))
(define-constant ERR_REPORT_FINALIZED (err u108))
(define-constant ERR_NOT_REGISTERED (err u109))

;; Score boundaries
(define-constant MAX_SCORE u100)
(define-constant MIN_JUDGES_REQUIRED u3)

;; Report status
(define-constant STATUS_PENDING u0)
(define-constant STATUS_VERIFIED u1)
(define-constant STATUS_REJECTED u2)
(define-constant STATUS_FINALIZED u3)

;; ========================================
;; Data Variables
;; ========================================

;; Total registered researchers
(define-data-var total-researchers uint u0)

;; Total vulnerability reports submitted
(define-data-var total-reports uint u0)

;; Total registered judges
(define-data-var total-judges uint u0)

;; ========================================
;; Data Maps
;; ========================================

;; Researcher profiles
(define-map researchers
    principal
    {
        registered-at: uint,
        total-reports: uint,
        verified-reports: uint,
        rejected-reports: uint,
        accuracy-score: uint,
        disclosure-score: uint,
        quality-score: uint,
        overall-reputation: uint,
        is-active: bool
    }
)

;; Authorized judges
(define-map judges
    principal
    {
        added-at: uint,
        total-judgments: uint,
        is-active: bool
    }
)

;; Vulnerability reports
(define-map vulnerability-reports
    uint
    {
        researcher: principal,
        submitted-at: uint,
        severity: uint,
        category: (string-ascii 50),
        status: uint,
        total-votes: uint,
        positive-votes: uint,
        accuracy-total: uint,
        disclosure-total: uint,
        quality-total: uint,
        is-finalized: bool
    }
)

;; Judge votes on reports
(define-map report-judgments
    { report-id: uint, judge: principal }
    {
        voted-at: uint,
        is-valid: bool,
        accuracy-score: uint,
        disclosure-score: uint,
        quality-score: uint
    }
)

;; Track if a judge has voted on a specific report
(define-map has-judged
    { report-id: uint, judge: principal }
    bool
)

;; ========================================
;; Private Functions
;; ========================================

;; Check if caller is contract owner
(define-private (is-owner)
    (is-eq tx-sender CONTRACT_OWNER)
)

;; Check if principal is a registered judge
(define-private (is-judge (judge principal))
    (match (map-get? judges judge)
        judge-data (get is-active judge-data)
        false
    )
)

;; Check if principal is a registered researcher
(define-private (is-researcher (researcher principal))
    (match (map-get? researchers researcher)
        researcher-data (get is-active researcher-data)
        false
    )
)

;; Calculate weighted average for reputation
(define-private (calculate-reputation (accuracy uint) (disclosure uint) (quality uint))
    (/ (+ (+ (* accuracy u40) (* disclosure u30)) (* quality u30)) u100)
)

;; Update researcher scores after report finalization
(define-private (update-researcher-scores
    (researcher principal)
    (is-verified bool)
    (avg-accuracy uint)
    (avg-disclosure uint)
    (avg-quality uint))
    (match (map-get? researchers researcher)
        researcher-data
        (let (
            (new-verified (if is-verified (+ (get verified-reports researcher-data) u1) (get verified-reports researcher-data)))
            (new-rejected (if is-verified (get rejected-reports researcher-data) (+ (get rejected-reports researcher-data) u1)))
            (total-with-new (+ (get total-reports researcher-data) u1))
            (old-accuracy (get accuracy-score researcher-data))
            (old-disclosure (get disclosure-score researcher-data))
            (old-quality (get quality-score researcher-data))
            (weight-old (get total-reports researcher-data))
        )
        (let (
            (new-accuracy (if (is-eq weight-old u0)
                avg-accuracy
                (/ (+ (* old-accuracy weight-old) avg-accuracy) total-with-new)))
            (new-disclosure (if (is-eq weight-old u0)
                avg-disclosure
                (/ (+ (* old-disclosure weight-old) avg-disclosure) total-with-new)))
            (new-quality (if (is-eq weight-old u0)
                avg-quality
                (/ (+ (* old-quality weight-old) avg-quality) total-with-new)))
        )
        (map-set researchers researcher {
            registered-at: (get registered-at researcher-data),
            total-reports: total-with-new,
            verified-reports: new-verified,
            rejected-reports: new-rejected,
            accuracy-score: new-accuracy,
            disclosure-score: new-disclosure,
            quality-score: new-quality,
            overall-reputation: (calculate-reputation new-accuracy new-disclosure new-quality),
            is-active: (get is-active researcher-data)
        })
        true))
        false
    )
)

;; ========================================
;; Public Functions
;; ========================================

;; Register a new researcher
(define-public (register-researcher)
    (let ((caller tx-sender))
        (asserts! (is-none (map-get? researchers caller)) ERR_ALREADY_EXISTS)
        (map-set researchers caller {
            registered-at: stacks-block-height,
            total-reports: u0,
            verified-reports: u0,
            rejected-reports: u0,
            accuracy-score: u0,
            disclosure-score: u0,
            quality-score: u0,
            overall-reputation: u0,
            is-active: true
        })
        (var-set total-researchers (+ (var-get total-researchers) u1))
        (ok true)
    )
)

;; Add a new judge (owner only)
(define-public (add-judge (judge principal))
    (begin
        (asserts! (is-owner) ERR_UNAUTHORIZED)
        (asserts! (is-none (map-get? judges judge)) ERR_ALREADY_EXISTS)
        (map-set judges judge {
            added-at: stacks-block-height,
            total-judgments: u0,
            is-active: true
        })
        (var-set total-judges (+ (var-get total-judges) u1))
        (ok true)
    )
)

;; Remove a judge (owner only)
(define-public (remove-judge (judge principal))
    (begin
        (asserts! (is-owner) ERR_UNAUTHORIZED)
        (asserts! (is-judge judge) ERR_NOT_JUDGE)
        (match (map-get? judges judge)
            judge-data
            (begin
                (map-set judges judge {
                    added-at: (get added-at judge-data),
                    total-judgments: (get total-judgments judge-data),
                    is-active: false
                })
                (ok true)
            )
            ERR_NOT_FOUND
        )
    )
)

;; Submit a vulnerability report
(define-public (submit-report (severity uint) (category (string-ascii 50)))
    (let (
        (caller tx-sender)
        (report-id (var-get total-reports))
    )
        (asserts! (is-researcher caller) ERR_NOT_REGISTERED)
        (asserts! (and (>= severity u1) (<= severity u10)) ERR_INVALID_PARAMS)
        (map-set vulnerability-reports report-id {
            researcher: caller,
            submitted-at: stacks-block-height,
            severity: severity,
            category: category,
            status: STATUS_PENDING,
            total-votes: u0,
            positive-votes: u0,
            accuracy-total: u0,
            disclosure-total: u0,
            quality-total: u0,
            is-finalized: false
        })
        (var-set total-reports (+ report-id u1))
        (ok report-id)
    )
)

;; Judge submits evaluation for a report
(define-public (judge-report
    (report-id uint)
    (is-valid bool)
    (accuracy-score uint)
    (disclosure-score uint)
    (quality-score uint))
    (let (
        (caller tx-sender)
    )
        (asserts! (is-judge caller) ERR_NOT_JUDGE)
        (asserts! (<= accuracy-score MAX_SCORE) ERR_INVALID_PARAMS)
        (asserts! (<= disclosure-score MAX_SCORE) ERR_INVALID_PARAMS)
        (asserts! (<= quality-score MAX_SCORE) ERR_INVALID_PARAMS)

        (match (map-get? vulnerability-reports report-id)
            report
            (begin
                (asserts! (not (get is-finalized report)) ERR_REPORT_FINALIZED)
                (asserts! (not (is-eq (get researcher report) caller)) ERR_SELF_JUDGE)
                (asserts! (is-none (map-get? has-judged { report-id: report-id, judge: caller })) ERR_ALREADY_JUDGED)

                ;; Record the judgment
                (map-set report-judgments { report-id: report-id, judge: caller } {
                    voted-at: stacks-block-height,
                    is-valid: is-valid,
                    accuracy-score: accuracy-score,
                    disclosure-score: disclosure-score,
                    quality-score: quality-score
                })

                ;; Mark that this judge has voted
                (map-set has-judged { report-id: report-id, judge: caller } true)

                ;; Update report vote counts
                (map-set vulnerability-reports report-id {
                    researcher: (get researcher report),
                    submitted-at: (get submitted-at report),
                    severity: (get severity report),
                    category: (get category report),
                    status: (get status report),
                    total-votes: (+ (get total-votes report) u1),
                    positive-votes: (if is-valid (+ (get positive-votes report) u1) (get positive-votes report)),
                    accuracy-total: (+ (get accuracy-total report) accuracy-score),
                    disclosure-total: (+ (get disclosure-total report) disclosure-score),
                    quality-total: (+ (get quality-total report) quality-score),
                    is-finalized: false
                })

                ;; Update judge stats
                (match (map-get? judges caller)
                    judge-data
                    (map-set judges caller {
                        added-at: (get added-at judge-data),
                        total-judgments: (+ (get total-judgments judge-data) u1),
                        is-active: (get is-active judge-data)
                    })
                    false
                )

                (ok true)
            )
            ERR_NOT_FOUND
        )
    )
)

;; Finalize a report after sufficient judges have voted
(define-public (finalize-report (report-id uint))
    (match (map-get? vulnerability-reports report-id)
        report
        (begin
            (asserts! (not (get is-finalized report)) ERR_REPORT_FINALIZED)
            (asserts! (>= (get total-votes report) MIN_JUDGES_REQUIRED) ERR_INSUFFICIENT_VOTES)

            (let (
                (total-votes (get total-votes report))
                (positive-votes (get positive-votes report))
                (is-verified (> positive-votes (/ total-votes u2)))
                (new-status (if is-verified STATUS_VERIFIED STATUS_REJECTED))
                (avg-accuracy (/ (get accuracy-total report) total-votes))
                (avg-disclosure (/ (get disclosure-total report) total-votes))
                (avg-quality (/ (get quality-total report) total-votes))
            )
                ;; Update report status
                (map-set vulnerability-reports report-id {
                    researcher: (get researcher report),
                    submitted-at: (get submitted-at report),
                    severity: (get severity report),
                    category: (get category report),
                    status: new-status,
                    total-votes: total-votes,
                    positive-votes: positive-votes,
                    accuracy-total: (get accuracy-total report),
                    disclosure-total: (get disclosure-total report),
                    quality-total: (get quality-total report),
                    is-finalized: true
                })

                ;; Update researcher scores
                (update-researcher-scores
                    (get researcher report)
                    is-verified
                    avg-accuracy
                    avg-disclosure
                    avg-quality)

                (ok { status: new-status, is-verified: is-verified })
            )
        )
        ERR_NOT_FOUND
    )
)

;; Deactivate researcher account
(define-public (deactivate-researcher)
    (let ((caller tx-sender))
        (match (map-get? researchers caller)
            researcher-data
            (begin
                (map-set researchers caller {
                    registered-at: (get registered-at researcher-data),
                    total-reports: (get total-reports researcher-data),
                    verified-reports: (get verified-reports researcher-data),
                    rejected-reports: (get rejected-reports researcher-data),
                    accuracy-score: (get accuracy-score researcher-data),
                    disclosure-score: (get disclosure-score researcher-data),
                    quality-score: (get quality-score researcher-data),
                    overall-reputation: (get overall-reputation researcher-data),
                    is-active: false
                })
                (ok true)
            )
            ERR_NOT_FOUND
        )
    )
)

;; Reactivate researcher account
(define-public (reactivate-researcher)
    (let ((caller tx-sender))
        (match (map-get? researchers caller)
            researcher-data
            (begin
                (map-set researchers caller {
                    registered-at: (get registered-at researcher-data),
                    total-reports: (get total-reports researcher-data),
                    verified-reports: (get verified-reports researcher-data),
                    rejected-reports: (get rejected-reports researcher-data),
                    accuracy-score: (get accuracy-score researcher-data),
                    disclosure-score: (get disclosure-score researcher-data),
                    quality-score: (get quality-score researcher-data),
                    overall-reputation: (get overall-reputation researcher-data),
                    is-active: true
                })
                (ok true)
            )
            ERR_NOT_FOUND
        )
    )
)

;; ========================================
;; Read-Only Functions
;; ========================================

;; Get researcher profile
(define-read-only (get-researcher (researcher principal))
    (map-get? researchers researcher)
)

;; Get researcher reputation score
(define-read-only (get-researcher-reputation (researcher principal))
    (match (map-get? researchers researcher)
        researcher-data (ok (get overall-reputation researcher-data))
        ERR_NOT_FOUND
    )
)

;; Get detailed researcher scores
(define-read-only (get-researcher-scores (researcher principal))
    (match (map-get? researchers researcher)
        researcher-data
        (ok {
            accuracy: (get accuracy-score researcher-data),
            disclosure: (get disclosure-score researcher-data),
            quality: (get quality-score researcher-data),
            overall: (get overall-reputation researcher-data)
        })
        ERR_NOT_FOUND
    )
)

;; Get vulnerability report
(define-read-only (get-report (report-id uint))
    (map-get? vulnerability-reports report-id)
)

;; Get report status
(define-read-only (get-report-status (report-id uint))
    (match (map-get? vulnerability-reports report-id)
        report (ok (get status report))
        ERR_NOT_FOUND
    )
)

;; Get judge information
(define-read-only (get-judge (judge principal))
    (map-get? judges judge)
)

;; Check if address is an active judge
(define-read-only (check-is-judge (address principal))
    (is-judge address)
)

;; Check if address is a registered researcher
(define-read-only (check-is-researcher (address principal))
    (is-researcher address)
)

;; Get judgment for a specific report by a specific judge
(define-read-only (get-judgment (report-id uint) (judge principal))
    (map-get? report-judgments { report-id: report-id, judge: judge })
)

;; Check if judge has already voted on a report
(define-read-only (has-judge-voted (report-id uint) (judge principal))
    (default-to false (map-get? has-judged { report-id: report-id, judge: judge }))
)

;; Get total statistics
(define-read-only (get-stats)
    {
        total-researchers: (var-get total-researchers),
        total-reports: (var-get total-reports),
        total-judges: (var-get total-judges)
    }
)

;; Get contract owner
(define-read-only (get-owner)
    CONTRACT_OWNER
)

;; Get minimum judges required for finalization
(define-read-only (get-min-judges-required)
    MIN_JUDGES_REQUIRED
)
