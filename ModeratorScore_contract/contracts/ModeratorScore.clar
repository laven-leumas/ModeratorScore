;; title: ModeratorScore
;; version: 1.0.0
;; summary: Community moderation reputation contract
;; description: Tracks moderation effectiveness, bias metrics, and appeal rates with community-validated scoring oracles

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-oracle (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-invalid-value (err u105))
(define-constant err-already-validated (err u106))
(define-constant err-not-validated (err u107))

;; Minimum validations required for oracle consensus
(define-constant min-oracle-validations u3)

;; data vars
;;
(define-data-var oracle-count uint u0)

;; data maps
;;

;; Moderator profile data
(define-map moderators
    principal
    {
        total-actions: uint,
        upheld-actions: uint,
        appealed-actions: uint,
        successful-appeals: uint,
        bias-reports: uint,
        effectiveness-score: uint,
        reputation: uint,
        active: bool
    }
)

;; Oracle registry for community validation
(define-map oracles
    principal
    {
        oracle-id: uint,
        validations-performed: uint,
        accuracy-score: uint,
        active: bool
    }
)

;; Moderation action tracking
(define-map moderation-actions
    uint
    {
        moderator: principal,
        action-type: (string-ascii 32),
        timestamp: uint,
        appealed: bool,
        appeal-successful: bool,
        validated: bool,
        validation-count: uint,
        validation-score: uint
    }
)

(define-data-var action-nonce uint u0)

;; Oracle validations for actions
(define-map action-validations
    {action-id: uint, oracle: principal}
    {
        score: uint,
        bias-detected: bool,
        timestamp: uint
    }
)

;; Bias metrics tracking
(define-map bias-metrics
    principal
    {
        false-positive-rate: uint,
        false-negative-rate: uint,
        consistency-score: uint,
        last-updated: uint
    }
)

;; public functions
;;

;; Register a new moderator
(define-public (register-moderator)
    (let
        ((moderator tx-sender))
        (asserts! (is-none (map-get? moderators moderator)) err-already-exists)
        (ok (map-set moderators moderator {
            total-actions: u0,
            upheld-actions: u0,
            appealed-actions: u0,
            successful-appeals: u0,
            bias-reports: u0,
            effectiveness-score: u100,
            reputation: u100,
            active: true
        }))
    )
)

;; Register a community oracle
(define-public (register-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? oracles oracle)) err-already-exists)
        (let
            ((new-oracle-id (+ (var-get oracle-count) u1)))
            (var-set oracle-count new-oracle-id)
            (ok (map-set oracles oracle {
                oracle-id: new-oracle-id,
                validations-performed: u0,
                accuracy-score: u100,
                active: true
            }))
        )
    )
)

;; Record a moderation action
(define-public (record-moderation-action (action-type (string-ascii 32)))
    (let
        (
            (moderator tx-sender)
            (mod-data (unwrap! (map-get? moderators moderator) err-not-found))
            (action-id (+ (var-get action-nonce) u1))
        )
        (asserts! (get active mod-data) err-unauthorized)

        ;; Create action record
        (map-set moderation-actions action-id {
            moderator: moderator,
            action-type: action-type,
            timestamp: stacks-block-height,
            appealed: false,
            appeal-successful: false,
            validated: false,
            validation-count: u0,
            validation-score: u0
        })

        ;; Update moderator stats
        (map-set moderators moderator
            (merge mod-data {total-actions: (+ (get total-actions mod-data) u1)})
        )

        (var-set action-nonce action-id)
        (ok action-id)
    )
)

;; Oracle validates a moderation action
(define-public (validate-action (action-id uint) (score uint) (bias-detected bool))
    (let
        (
            (oracle tx-sender)
            (oracle-data (unwrap! (map-get? oracles oracle) err-invalid-oracle))
            (action-data (unwrap! (map-get? moderation-actions action-id) err-not-found))
            (validation-key {action-id: action-id, oracle: oracle})
        )
        (asserts! (get active oracle-data) err-unauthorized)
        (asserts! (<= score u100) err-invalid-value)
        (asserts! (is-none (map-get? action-validations validation-key)) err-already-validated)

        ;; Record validation
        (map-set action-validations validation-key {
            score: score,
            bias-detected: bias-detected,
            timestamp: stacks-block-height
        })

        ;; Update action validation count and score
        (let
            (
                (new-count (+ (get validation-count action-data) u1))
                (current-score (get validation-score action-data))
                (new-score (/ (+ (* current-score (get validation-count action-data)) score) new-count))
            )
            (map-set moderation-actions action-id
                (merge action-data {
                    validation-count: new-count,
                    validation-score: new-score,
                    validated: (>= new-count min-oracle-validations)
                })
            )
        )

        ;; Update oracle stats
        (map-set oracles oracle
            (merge oracle-data {
                validations-performed: (+ (get validations-performed oracle-data) u1)
            })
        )

        ;; Update moderator effectiveness if validated
        (if (>= (+ (get validation-count action-data) u1) min-oracle-validations)
            (update-moderator-effectiveness (get moderator action-data))
            (ok true)
        )
    )
)

;; File an appeal against a moderation action
(define-public (file-appeal (action-id uint))
    (let
        (
            (action-data (unwrap! (map-get? moderation-actions action-id) err-not-found))
            (moderator (get moderator action-data))
            (mod-data (unwrap! (map-get? moderators moderator) err-not-found))
        )
        (asserts! (not (get appealed action-data)) err-already-exists)

        ;; Mark action as appealed
        (map-set moderation-actions action-id
            (merge action-data {appealed: true})
        )

        ;; Update moderator stats
        (map-set moderators moderator
            (merge mod-data {
                appealed-actions: (+ (get appealed-actions mod-data) u1)
            })
        )

        (ok true)
    )
)

;; Resolve an appeal (owner or oracle consensus)
(define-public (resolve-appeal (action-id uint) (successful bool))
    (let
        (
            (action-data (unwrap! (map-get? moderation-actions action-id) err-not-found))
            (moderator (get moderator action-data))
            (mod-data (unwrap! (map-get? moderators moderator) err-not-found))
        )
        (asserts! (or (is-eq tx-sender contract-owner) (is-some (map-get? oracles tx-sender))) err-unauthorized)
        (asserts! (get appealed action-data) err-not-found)
        (asserts! (get validated action-data) err-not-validated)

        ;; Update action with appeal result
        (map-set moderation-actions action-id
            (merge action-data {appeal-successful: successful})
        )

        ;; Update moderator stats
        (if successful
            (map-set moderators moderator
                (merge mod-data {
                    successful-appeals: (+ (get successful-appeals mod-data) u1)
                })
            )
            (map-set moderators moderator
                (merge mod-data {
                    upheld-actions: (+ (get upheld-actions mod-data) u1)
                })
            )
        )

        ;; Update effectiveness and bias metrics
        (update-moderator-effectiveness moderator)
    )
)

;; Report bias for a moderator
(define-public (report-bias (moderator principal))
    (let
        ((mod-data (unwrap! (map-get? moderators moderator) err-not-found)))
        (map-set moderators moderator
            (merge mod-data {
                bias-reports: (+ (get bias-reports mod-data) u1)
            })
        )
        (update-bias-metrics moderator)
    )
)

;; read only functions
;;

;; Get moderator profile
(define-read-only (get-moderator (moderator principal))
    (ok (map-get? moderators moderator))
)

;; Get oracle info
(define-read-only (get-oracle (oracle principal))
    (ok (map-get? oracles oracle))
)

;; Get moderation action
(define-read-only (get-action (action-id uint))
    (ok (map-get? moderation-actions action-id))
)

;; Get bias metrics
(define-read-only (get-bias-metrics (moderator principal))
    (ok (map-get? bias-metrics moderator))
)

;; Calculate appeal rate for a moderator
(define-read-only (get-appeal-rate (moderator principal))
    (let
        ((mod-data (unwrap! (map-get? moderators moderator) err-not-found)))
        (if (> (get total-actions mod-data) u0)
            (ok (/ (* (get appealed-actions mod-data) u100) (get total-actions mod-data)))
            (ok u0)
        )
    )
)

;; Calculate successful appeal rate
(define-read-only (get-successful-appeal-rate (moderator principal))
    (let
        ((mod-data (unwrap! (map-get? moderators moderator) err-not-found)))
        (if (> (get appealed-actions mod-data) u0)
            (ok (/ (* (get successful-appeals mod-data) u100) (get appealed-actions mod-data)))
            (ok u0)
        )
    )
)

;; Get action validation status
(define-read-only (get-action-validation (action-id uint) (oracle principal))
    (ok (map-get? action-validations {action-id: action-id, oracle: oracle}))
)

;; Get overall effectiveness score
(define-read-only (get-effectiveness-score (moderator principal))
    (let
        ((mod-data (unwrap! (map-get? moderators moderator) err-not-found)))
        (ok (get effectiveness-score mod-data))
    )
)

;; private functions
;;

;; Update moderator effectiveness based on actions and appeals
(define-private (update-moderator-effectiveness (moderator principal))
    (let
        (
            (mod-data (unwrap! (map-get? moderators moderator) err-not-found))
            (total (get total-actions mod-data))
            (upheld (get upheld-actions mod-data))
            (successful-appeals (get successful-appeals mod-data))
            (bias-reports (get bias-reports mod-data))
        )
        (if (> total u0)
            (let
                (
                    ;; Base effectiveness: upheld actions / total actions
                    (base-score (/ (* upheld u100) total))
                    ;; Penalty for successful appeals (reduces score)
                    (appeal-penalty (/ (* successful-appeals u10) total))
                    ;; Penalty for bias reports
                    (bias-penalty (/ (* bias-reports u5) total))
                    ;; Calculate final score
                    (final-score (if (> base-score (+ appeal-penalty bias-penalty))
                        (- base-score (+ appeal-penalty bias-penalty))
                        u0
                    ))
                    ;; Update reputation based on effectiveness
                    (new-reputation (if (>= final-score u80) u100
                        (if (>= final-score u60) u80
                        (if (>= final-score u40) u60
                        u40))))
                )
                (ok (map-set moderators moderator
                    (merge mod-data {
                        effectiveness-score: final-score,
                        reputation: new-reputation
                    })
                ))
            )
            (ok true)
        )
    )
)

;; Update bias metrics for a moderator
(define-private (update-bias-metrics (moderator principal))
    (let
        (
            (mod-data (unwrap! (map-get? moderators moderator) err-not-found))
            (total (get total-actions mod-data))
            (successful-appeals (get successful-appeals mod-data))
            (bias-reports (get bias-reports mod-data))
        )
        (if (> total u0)
            (let
                (
                    ;; False positive rate: successful appeals / total actions
                    (false-pos (/ (* successful-appeals u100) total))
                    ;; Consistency score based on bias reports
                    (consistency (if (> bias-reports u0)
                        (- u100 (/ (* bias-reports u100) total))
                        u100
                    ))
                )
                (ok (map-set bias-metrics moderator {
                    false-positive-rate: false-pos,
                    false-negative-rate: u0, ;; Would need additional data to calculate
                    consistency-score: consistency,
                    last-updated: stacks-block-height
                }))
            )
            (ok true)
        )
    )
)
