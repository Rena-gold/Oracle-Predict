;; Oracle Predict - Multi-source prediction aggregation with accuracy weighting
;; Built for STX Blockchain in Clarity

;; Contract constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-oracle-not-found (err u101))
(define-constant err-prediction-not-found (err u102))
(define-constant err-already-resolved (err u103))
(define-constant err-invalid-accuracy (err u104))
(define-constant err-prediction-expired (err u105))
(define-constant err-insufficient-oracles (err u106))

;; Data variables
(define-data-var oracle-counter uint u0)
(define-data-var prediction-counter uint u0)
(define-data-var min-oracles uint u3)
(define-data-var accuracy-threshold uint u70) ;; 70% minimum accuracy

;; Oracle structure
(define-map oracles
  { oracle-id: uint }
  {
    address: principal,
    name: (string-ascii 50),
    total-predictions: uint,
    correct-predictions: uint,
    accuracy-score: uint, ;; percentage (0-100)
    is-active: bool,
    reputation: uint
  }
)

;; Prediction structure
(define-map predictions
  { prediction-id: uint }
  {
    question: (string-ascii 200),
    creator: principal,
    expiry-block: uint,
    is-resolved: bool,
    final-result: (optional bool),
    total-stake: uint,
    oracle-count: uint
  }
)

;; Oracle submissions for each prediction
(define-map oracle-submissions
  { prediction-id: uint, oracle-id: uint }
  {
    prediction-value: bool,
    confidence: uint, ;; 1-100
    stake-amount: uint,
    submission-block: uint
  }
)

;; Oracle registration mapping
(define-map oracle-addresses
  { address: principal }
  { oracle-id: uint }
)

;; Public functions

;; Register a new oracle
(define-public (register-oracle (name (string-ascii 50)))
  (let
    (
      (new-oracle-id (+ (var-get oracle-counter) u1))
    )
    (asserts! (is-none (map-get? oracle-addresses {address: tx-sender})) (err u107))
    (map-set oracles
      {oracle-id: new-oracle-id}
      {
        address: tx-sender,
        name: name,
        total-predictions: u0,
        correct-predictions: u0,
        accuracy-score: u100,
        is-active: true,
        reputation: u100
      }
    )
    (map-set oracle-addresses {address: tx-sender} {oracle-id: new-oracle-id})
    (var-set oracle-counter new-oracle-id)
    (ok new-oracle-id)
  )
)

;; Create a new prediction
(define-public (create-prediction (question (string-ascii 200)) (expiry-blocks uint))
  (let
    (
      (new-prediction-id (+ (var-get prediction-counter) u1))
      (expiry-block (+ stacks-block-height expiry-blocks))
    )
    (map-set predictions
      {prediction-id: new-prediction-id}
      {
        question: question,
        creator: tx-sender,
        expiry-block: expiry-block,
        is-resolved: false,
        final-result: none,
        total-stake: u0,
        oracle-count: u0
      }
    )
    (var-set prediction-counter new-prediction-id)
    (ok new-prediction-id)
  )
)

;; Submit oracle prediction
(define-public (submit-prediction (prediction-id uint) (prediction-value bool) (confidence uint))
  (let
    (
      (oracle-ref (unwrap! (get-oracle-id-by-address-private tx-sender) err-oracle-not-found))
      (oracle-id (get oracle-id oracle-ref))
      (prediction-data (unwrap! (map-get? predictions {prediction-id: prediction-id}) err-prediction-not-found))
      (stake-amount u1000000) ;; 1 STX in microSTX
    )
    (asserts! (get is-active (unwrap! (map-get? oracles {oracle-id: oracle-id}) err-oracle-not-found)) (err u108))
    (asserts! (not (get is-resolved prediction-data)) err-already-resolved)
    (asserts! (< stacks-block-height (get expiry-block prediction-data)) err-prediction-expired)
    (asserts! (and (>= confidence u1) (<= confidence u100)) (err u109))
    
    ;; Store oracle submission
    (map-set oracle-submissions
      {prediction-id: prediction-id, oracle-id: oracle-id}
      {
        prediction-value: prediction-value,
        confidence: confidence,
        stake-amount: stake-amount,
        submission-block: stacks-block-height
      }
    )
    
    ;; Update prediction oracle count
    (map-set predictions
      {prediction-id: prediction-id}
      (merge prediction-data {oracle-count: (+ (get oracle-count prediction-data) u1)})
    )
    
    (ok true)
  )
)

;; Resolve prediction using weighted aggregation
(define-public (resolve-prediction (prediction-id uint))
  (let
    (
      (prediction-data (unwrap! (map-get? predictions {prediction-id: prediction-id}) err-prediction-not-found))
    )
    (asserts! (>= stacks-block-height (get expiry-block prediction-data)) (err u110))
    (asserts! (not (get is-resolved prediction-data)) err-already-resolved)
    (asserts! (>= (get oracle-count prediction-data) (var-get min-oracles)) err-insufficient-oracles)
    
    (let
      (
        (aggregated-result (calculate-weighted-result prediction-id))
      )
      ;; Update prediction with final result
      (map-set predictions
        {prediction-id: prediction-id}
        (merge prediction-data 
          {
            is-resolved: true,
            final-result: aggregated-result
          }
        )
      )
      
      ;; Update oracle accuracies
      (update-oracle-accuracies prediction-id (default-to false aggregated-result))
      (ok aggregated-result)
    )
  )
)

;; Private functions

;; Get oracle ID by address
(define-private (get-oracle-id-by-address-private (oracle-address principal))
  (map-get? oracle-addresses {address: oracle-address})
)

;; Calculate weighted result based on oracle accuracy and confidence
(define-private (calculate-weighted-result (prediction-id uint))
  (let
    (
      (result (fold calculate-oracle-weight (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) {total-weight: u0, weighted-true: u0, prediction-id: prediction-id}))
    )
    (if (> (get total-weight result) u0)
        (some (> (* (get weighted-true result) u100) (* (get total-weight result) u50)))
        none
    )
  )
)

;; Helper function for fold operation
(define-private (calculate-oracle-weight (oracle-id uint) (acc {total-weight: uint, weighted-true: uint, prediction-id: uint}))
  (match (map-get? oracle-submissions {prediction-id: (get prediction-id acc), oracle-id: oracle-id})
    submission 
    (match (map-get? oracles {oracle-id: oracle-id})
      oracle-data
      (let
        (
          (weight (* (get accuracy-score oracle-data) (get confidence submission)))
          (weighted-value (if (get prediction-value submission) weight u0))
        )
        {
          total-weight: (+ (get total-weight acc) weight),
          weighted-true: (+ (get weighted-true acc) weighted-value),
          prediction-id: (get prediction-id acc)
        }
      )
      acc
    )
    acc
  )
)

;; Update oracle accuracies after prediction resolution
(define-private (update-oracle-accuracies (prediction-id uint) (correct-result bool))
  (fold update-single-oracle-accuracy (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) {prediction-id: prediction-id, correct-result: correct-result})
)

;; Helper function to update individual oracle accuracy
(define-private (update-single-oracle-accuracy (oracle-id uint) (data {prediction-id: uint, correct-result: bool}))
  (match (map-get? oracle-submissions {prediction-id: (get prediction-id data), oracle-id: oracle-id})
    submission
    (match (map-get? oracles {oracle-id: oracle-id})
      oracle-data
      (let
        (
          (was-correct (is-eq (get prediction-value submission) (get correct-result data)))
          (new-total (+ (get total-predictions oracle-data) u1))
          (new-correct (if was-correct (+ (get correct-predictions oracle-data) u1) (get correct-predictions oracle-data)))
          (new-accuracy (if (> new-total u0) (/ (* new-correct u100) new-total) u0))
        )
        (map-set oracles
          {oracle-id: oracle-id}
          (merge oracle-data
            {
              total-predictions: new-total,
              correct-predictions: new-correct,
              accuracy-score: new-accuracy
            }
          )
        )
        data
      )
      data
    )
    data
  )
)

;; Read-only functions

;; Get oracle information
(define-read-only (get-oracle (oracle-id uint))
  (map-get? oracles {oracle-id: oracle-id})
)

;; Get prediction information
(define-read-only (get-prediction (prediction-id uint))
  (map-get? predictions {prediction-id: prediction-id})
)

;; Get oracle submission for a prediction
(define-read-only (get-oracle-submission (prediction-id uint) (oracle-id uint))
  (map-get? oracle-submissions {prediction-id: prediction-id, oracle-id: oracle-id})
)

;; Get oracle ID by address
(define-read-only (get-oracle-id-by-address (oracle-address principal))
  (map-get? oracle-addresses {address: oracle-address})
)

;; Check if prediction can be resolved
(define-read-only (can-resolve-prediction (prediction-id uint))
  (match (map-get? predictions {prediction-id: prediction-id})
    prediction-data
    (and
      (>= stacks-block-height (get expiry-block prediction-data))
      (not (get is-resolved prediction-data))
      (>= (get oracle-count prediction-data) (var-get min-oracles))
    )
    false
  )
)

;; Owner-only functions

;; Update minimum required oracles
(define-public (set-min-oracles (new-min uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set min-oracles new-min)
    (ok true)
  )
)

;; Deactivate an oracle
(define-public (deactivate-oracle (oracle-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? oracles {oracle-id: oracle-id})
      oracle-data
      (begin
        (map-set oracles
          {oracle-id: oracle-id}
          (merge oracle-data {is-active: false})
        )
        (ok true)
      )
      err-oracle-not-found
    )
  )
)