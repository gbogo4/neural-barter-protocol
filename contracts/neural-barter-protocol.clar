;; Brain
 Trust Barter System
;; A decentralized cognitive resource sharing ecosystem with merit assessment
;; and collaborative arrangement framework for neural exchange activities


;; =============================================================================
;; NEURAL NODE REGISTRY
;; =============================================================================

;; Neural node operational parameters
(define-constant barrier-resource-insufficient (err u201))
(define-constant barrier-timespan-inappropriate (err u202))
(define-constant barrier-compensation-inappropriate (err u203))
(define-constant barrier-capacity-exhausted (err u204))
(define-constant barrier-privileges-insufficient (err u205))
(define-constant barrier-range-violation (err u215))
(define-constant barrier-null-operation-rejected (err u210))
(define-constant barrier-allocation-exceeded (err u211))

;; Node state repositories
(define-data-var aggregate-cognitive-capacity uint u0)
(define-map node-cognitive-repository principal uint)
(define-map node-token-repository principal uint)
(define-map neural-exchange-directory {node: principal} {timespan: uint, compensation: uint})

;; =============================================================================
;; MERIT ASSESSMENT ARCHITECTURE
;; =============================================================================

;; Merit tracking data repositories
(define-map neural-appraisals {synapse-facilitator: principal, appraiser: principal} uint)
(define-map appraisal-tally principal uint)
(define-map appraisal-summation principal uint)

;; =============================================================================
;; COGNITIVE VAULT SUPERVISION
;; =============================================================================

;; Protocol steward identification
(define-constant steward-entity tx-sender)

;; Protocol operational thresholds
(define-data-var cognitive-unit-baseline uint u10)
(define-data-var node-cognitive-threshold uint u100)
(define-data-var ecosystem-facilitation-quota uint u10)
(define-data-var collective-cognitive-ceiling uint u1000)

;; Operational barrier indicators
(define-constant barrier-authorization-lacking (err u200))
(define-constant barrier-specification-invalid (err u212))
(define-constant barrier-threshold-surpassed (err u213))
(define-constant barrier-saturation-reached (err u214))

;; =============================================================================
;; SYNAPTIC EXCHANGE FRAMEWORK
;; =============================================================================

;; Exchange proposal registry
(define-map neural-exchange-arrangements
  {arrangement-sequence: uint}
  {
    originator: principal,
    facilitator: principal,
    timespan: uint,
    compensation: uint,
    condition: uint, ;; 0=pending, 1=accepted, 2=rejected, 3=completed
    chronostamp: uint
  }
)
(define-data-var arrangement-sequence-tracker uint u1)

;; =============================================================================
;; OPERATIONAL UTILITIES
;; =============================================================================

;; Calculate ecosystem contribution for neural exchanges
(define-private (determine-exchange-contribution (magnitude uint))
  (/ (* magnitude (var-get ecosystem-facilitation-quota)) u100))

;; Maintain cognitive capacity equilibrium
(define-private (recalibrate-cognitive-capacity (adjustment int))
  (let (
    (current-capacity (var-get aggregate-cognitive-capacity))
    (adjusted-capacity (if (< adjustment 0)
                     (if (>= current-capacity (to-uint (- 0 adjustment)))
                         (- current-capacity (to-uint (- 0 adjustment)))
                         u0)
                     (+ current-capacity (to-uint adjustment))))
  )
    (asserts! (<= adjusted-capacity (var-get collective-cognitive-ceiling)) barrier-capacity-exhausted)
    (var-set aggregate-cognitive-capacity adjusted-capacity)
    (ok true)))

;; =============================================================================
;; NODE INITIALIZATION
;; =============================================================================

;; Register cognitive capacity to node
;; Enables participants to declare their available cognitive resources
;; @param timespan: cognitive hours to contribute to the ecosystem
(define-public (allocate-cognitive-resources (timespan uint))
  (let (
    (existing-resources (default-to u0 (map-get? node-cognitive-repository tx-sender)))
    (maximum-permitted (var-get node-cognitive-threshold))
    (updated-resources (+ existing-resources timespan))
  )
    (asserts! (> timespan u0) barrier-timespan-inappropriate)
    (asserts! (<= updated-resources maximum-permitted) barrier-allocation-exceeded)
    (map-set node-cognitive-repository tx-sender updated-resources)
    (ok updated-resources)))

;; =============================================================================
;; EXCHANGE ECOSYSTEM OPERATIONS
;; =============================================================================

;; Broadcast cognitive availability to ecosystem
(define-public (broadcast-cognitive-availability (timespan uint) (compensation uint))
  (let (
    (available-resources (default-to u0 (map-get? node-cognitive-repository tx-sender)))
    (current-broadcast (get timespan (default-to {timespan: u0, compensation: u0} 
                                    (map-get? neural-exchange-directory {node: tx-sender}))))
    (updated-broadcast (+ timespan current-broadcast))
  )
    (asserts! (> timespan u0) barrier-timespan-inappropriate)
    (asserts! (> compensation u0) barrier-compensation-inappropriate)
    (asserts! (>= available-resources updated-broadcast) barrier-resource-insufficient)
    (try! (recalibrate-cognitive-capacity (to-int timespan)))
    (map-set neural-exchange-directory {node: tx-sender} 
             {timespan: updated-broadcast, compensation: compensation})
    (ok true)))

;; Remove cognitive resources from ecosystem
(define-public (retract-cognitive-availability (timespan uint))
  (let (
    (current-broadcast (get timespan (default-to {timespan: u0, compensation: u0} 
                                    (map-get? neural-exchange-directory {node: tx-sender}))))
  )
    (asserts! (>= current-broadcast timespan) barrier-resource-insufficient)
    (try! (recalibrate-cognitive-capacity (to-int (- timespan))))
    (map-set neural-exchange-directory {node: tx-sender} 
             {timespan: (- current-broadcast timespan), 
              compensation: (get compensation (default-to {timespan: u0, compensation: u0} 
                                       (map-get? neural-exchange-directory {node: tx-sender})))})
    (ok true)))

;; Establish neural exchange connection
(define-public (establish-neural-connection (facilitator principal) (timespan uint))
  (let (
    (availability-data (default-to {timespan: u0, compensation: u0} 
                   (map-get? neural-exchange-directory {node: facilitator})))
    (exchange-value (* timespan (get compensation availability-data)))
    (ecosystem-contribution (determine-exchange-contribution exchange-value))
    (total-exchange-cost (+ exchange-value ecosystem-contribution))
    (facilitator-resources (default-to u0 (map-get? node-cognitive-repository facilitator)))
    (connector-tokens (default-to u0 (map-get? node-token-repository tx-sender)))
    (facilitator-tokens (default-to u0 (map-get? node-token-repository facilitator)))
  )
    (asserts! (not (is-eq tx-sender facilitator)) barrier-privileges-insufficient)
    (asserts! (> timespan u0) barrier-timespan-inappropriate)
    (asserts! (>= (get timespan availability-data) timespan) barrier-resource-insufficient)
    (asserts! (>= facilitator-resources timespan) barrier-resource-insufficient)
    (asserts! (>= connector-tokens total-exchange-cost) barrier-resource-insufficient)

    ;; Update facilitator cognitive inventory
    (map-set node-cognitive-repository facilitator (- facilitator-resources timespan))
    (map-set neural-exchange-directory {node: facilitator} 
             {timespan: (- (get timespan availability-data) timespan), 
              compensation: (get compensation availability-data)})

    ;; Process token exchanges
    (map-set node-token-repository tx-sender (- connector-tokens total-exchange-cost))
    (map-set node-cognitive-repository tx-sender 
             (+ (default-to u0 (map-get? node-cognitive-repository tx-sender)) timespan))

    ;; Distribute tokens to facilitator
    (map-set node-token-repository facilitator (+ facilitator-tokens exchange-value))

    ;; Allocate ecosystem contribution
    (map-set node-token-repository steward-entity 
             (+ (default-to u0 (map-get? node-token-repository steward-entity)) ecosystem-contribution))

    (ok true)))

;; =============================================================================
;; ECOSYSTEM GOVERNANCE
;; =============================================================================

;; Reconfigure ecosystem parameters
;; Allows ecosystem steward to adjust operational parameters
;; @param updated-baseline: new foundation value for cognitive tokens
;; @param updated-threshold: new maximum cognitive hours per node
;; @param updated-quota: new ecosystem facilitation percentage
;; @param updated-ceiling: new collective capacity boundary
(define-public (reconfigure-ecosystem-parameters 
                (updated-baseline uint) 
                (updated-threshold uint) 
                (updated-quota uint) 
                (updated-ceiling uint))
  (begin
    (asserts! (is-eq tx-sender steward-entity) barrier-authorization-lacking)
    (asserts! (<= updated-quota u100) barrier-specification-invalid)
    (asserts! (> updated-baseline u0) barrier-compensation-inappropriate)
    (asserts! (> updated-threshold u0) barrier-threshold-surpassed)
    (asserts! (>= updated-ceiling (var-get aggregate-cognitive-capacity)) barrier-saturation-reached)

    (var-set cognitive-unit-baseline updated-baseline)
    (var-set node-cognitive-threshold updated-threshold)
    (var-set ecosystem-facilitation-quota updated-quota)
    (var-set collective-cognitive-ceiling updated-ceiling)

    (ok true)))

;; =============================================================================
;; MERIT ASSESSMENT FUNCTIONS
;; =============================================================================

;; Submit facilitator assessment
;; Enables nodes to evaluate facilitators after neural exchange
;; @param facilitator: the principal of the facilitator being assessed
;; @param rating: the assessment value (1-5) assigned to the facilitator
(define-public (assess-facilitator (facilitator principal) (rating uint))
  (let (
    (assessor tx-sender)
    (prior-assessment (default-to u0 (map-get? neural-appraisals 
                                        {synapse-facilitator: facilitator, appraiser: assessor})))
    (current-assessments (default-to u0 (map-get? appraisal-tally facilitator)))
    (current-aggregate (default-to u0 (map-get? appraisal-summation facilitator)))
    (adjusted-assessments (if (is-eq prior-assessment u0) (+ current-assessments u1) current-assessments))
    (adjusted-aggregate (+ (- current-aggregate prior-assessment) rating))
  )
    (asserts! (not (is-eq assessor facilitator)) barrier-privileges-insufficient)
    (asserts! (and (>= rating u1) (<= rating u5)) barrier-range-violation)

    ;; Update merit data
    (map-set neural-appraisals {synapse-facilitator: facilitator, appraiser: assessor} rating)
    (map-set appraisal-tally facilitator adjusted-assessments)
    (map-set appraisal-summation facilitator adjusted-aggregate)

    (ok true)))

;; =============================================================================
;; ARRANGEMENT FRAMEWORK
;; =============================================================================

;; Initialize neural exchange arrangement
;; Creates a structured arrangement for cognitive resource exchange
;; @param facilitator: principal of the cognitive resource provider
;; @param timespan: requested cognitive exchange duration
;; @param proposed-compensation: rate offered for the exchange
(define-public (initialize-neural-arrangement (facilitator principal) (timespan uint) (proposed-compensation uint))
  (let (
    (originator tx-sender)
    (arrangement-id (var-get arrangement-sequence-tracker))
    (availability-data (default-to {timespan: u0, compensation: u0} 
                   (map-get? neural-exchange-directory {node: facilitator})))
    (exchange-value (* timespan proposed-compensation))
    (ecosystem-contribution (determine-exchange-contribution exchange-value))
    (total-cost (+ exchange-value ecosystem-contribution))
    (originator-balance (default-to u0 (map-get? node-token-repository originator)))
  )
    (asserts! (not (is-eq originator facilitator)) barrier-privileges-insufficient)
    (asserts! (> timespan u0) barrier-timespan-inappropriate)
    (asserts! (>= (get timespan availability-data) timespan) barrier-resource-insufficient)
    (asserts! (> proposed-compensation u0) barrier-compensation-inappropriate)
    (asserts! (>= originator-balance total-cost) barrier-resource-insufficient)

    ;; Register the arrangement
    (map-set neural-exchange-arrangements
      {arrangement-sequence: arrangement-id}
      {
        originator: originator,
        facilitator: facilitator,
        timespan: timespan,
        compensation: proposed-compensation,
        condition: u0, ;; pending response
        chronostamp: block-height
      }
    )

    ;; Reserve tokens for the arrangement
    (map-set node-token-repository originator (- originator-balance total-cost))

    ;; Increment arrangement identifier
    (var-set arrangement-sequence-tracker (+ arrangement-id u1))

    (ok arrangement-id)))

;; =============================================================================
;; TOKEN OPERATIONS
;; =============================================================================

;; Supply tokens to node account
;; Enables nodes to add tokens for future neural exchanges
;; @param quantity: token amount to contribute
(define-public (provision-token-supply (quantity uint))
  (let (
    (node tx-sender)
    (existing-balance (default-to u0 (map-get? node-token-repository node)))
    (updated-balance (+ existing-balance quantity))
  )
    (asserts! (> quantity u0) barrier-null-operation-rejected)
    (try! (stx-transfer? quantity node (as-contract tx-sender)))
    (map-set node-token-repository node updated-balance)
    (ok updated-balance)))

