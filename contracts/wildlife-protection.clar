;; Wildlife Habitat Protection Contract
;; Monitors development impacts on endangered species and ecosystems

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-INVALID-INPUT (err u501))
(define-constant ERR-HABITAT-NOT-FOUND (err u502))
(define-constant ERR-ALREADY-EXISTS (err u503))
(define-constant ERR-INVALID-POPULATION-COUNT (err u504))

;; Data Variables
(define-data-var next-habitat-id uint u1)
(define-data-var next-species-id uint u1)
(define-data-var next-impact-id uint u1)

;; Data Maps
(define-map protected-habitats
  uint
  {
    coordinates: {lat: int, lon: int},
    area-size: uint,
    habitat-type: (string-ascii 30),
    protection-level: (string-ascii 20),
    designation-date: uint,
    managing-authority: principal,
    active: bool
  }
)

(define-map endangered-species
  uint
  {
    species-name: (string-ascii 50),
    scientific-name: (string-ascii 60),
    conservation-status: (string-ascii 25),
    population-estimate: uint,
    habitat-requirements: (string-ascii 100),
    threat-level: (string-ascii 15),
    last-updated: uint
  }
)

(define-map habitat-species
  {habitat-id: uint, species-id: uint}
  {
    population-count: uint,
    breeding-pairs: uint,
    seasonal-presence: (string-ascii 20),
    population-trend: (string-ascii 15),
    last-survey: uint,
    surveyor: principal
  }
)

(define-map development-impacts
  uint
  {
    habitat-id: uint,
    development-type: (string-ascii 40),
    impact-area: uint,
    severity-level: (string-ascii 15),
    developer: principal,
    mitigation-required: bool,
    impact-date: uint,
    status: (string-ascii 20)
  }
)

(define-map conservation-actions
  uint
  {
    habitat-id: uint,
    action-type: (string-ascii 40),
    description: (string-ascii 150),
    budget-allocated: uint,
    timeline-months: uint,
    responsible-party: principal,
    status: (string-ascii 20),
    effectiveness-score: uint
  }
)

(define-map authorized-surveyors principal bool)
(define-map authorized-developers principal bool)

;; Authorization Functions
(define-public (add-surveyor (surveyor principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set authorized-surveyors surveyor true))
  )
)

(define-public (add-developer (developer principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set authorized-developers developer true))
  )
)

(define-public (remove-surveyor (surveyor principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-delete authorized-surveyors surveyor))
  )
)

;; Habitat Management
(define-public (designate-protected-habitat (coordinates {lat: int, lon: int}) (area uint) (habitat-type (string-ascii 30)) (protection-level (string-ascii 20)))
  (let (
    (habitat-id (var-get next-habitat-id))
    (designation-date (unwrap-panic (get-block-info? time (- block-height u1))))
  )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> area u0) ERR-INVALID-INPUT)
    (asserts! (is-none (map-get? protected-habitats habitat-id)) ERR-ALREADY-EXISTS)
    (map-set protected-habitats habitat-id {
      coordinates: coordinates,
      area-size: area,
      habitat-type: habitat-type,
      protection-level: protection-level,
      designation-date: designation-date,
      managing-authority: tx-sender,
      active: true
    })
    (var-set next-habitat-id (+ habitat-id u1))
    (ok habitat-id)
  )
)

(define-public (update-protection-level (habitat-id uint) (new-level (string-ascii 20)))
  (let ((habitat (unwrap! (map-get? protected-habitats habitat-id) ERR-HABITAT-NOT-FOUND)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set protected-habitats habitat-id (merge habitat {protection-level: new-level}))
    (ok true)
  )
)

;; Species Management
(define-public (register-endangered-species (species-name (string-ascii 50)) (scientific-name (string-ascii 60)) (status (string-ascii 25)) (population uint) (requirements (string-ascii 100)) (threat-level (string-ascii 15)))
  (let (
    (species-id (var-get next-species-id))
    (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
  )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (>= population u0) ERR-INVALID-POPULATION-COUNT)
    (map-set endangered-species species-id {
      species-name: species-name,
      scientific-name: scientific-name,
      conservation-status: status,
      population-estimate: population,
      habitat-requirements: requirements,
      threat-level: threat-level,
      last-updated: current-time
    })
    (var-set next-species-id (+ species-id u1))
    (ok species-id)
  )
)

(define-public (update-species-population (species-id uint) (new-population uint) (new-status (string-ascii 25)))
  (let (
    (species (unwrap! (map-get? endangered-species species-id) ERR-INVALID-INPUT))
    (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
  )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (>= new-population u0) ERR-INVALID-POPULATION-COUNT)
    (map-set endangered-species species-id (merge species {
      population-estimate: new-population,
      conservation-status: new-status,
      last-updated: current-time
    }))
    (ok true)
  )
)

;; Population Surveys
(define-public (conduct-population-survey (habitat-id uint) (species-id uint) (population-count uint) (breeding-pairs uint) (seasonal-presence (string-ascii 20)) (trend (string-ascii 15)))
  (let (
    (habitat (unwrap! (map-get? protected-habitats habitat-id) ERR-HABITAT-NOT-FOUND))
    (species (unwrap! (map-get? endangered-species species-id) ERR-INVALID-INPUT))
    (survey-date (unwrap-panic (get-block-info? time (- block-height u1))))
  )
    (asserts! (default-to false (map-get? authorized-surveyors tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (>= population-count u0) ERR-INVALID-POPULATION-COUNT)
    (asserts! (get active habitat) ERR-HABITAT-NOT-FOUND)
    (map-set habitat-species {habitat-id: habitat-id, species-id: species-id} {
      population-count: population-count,
      breeding-pairs: breeding-pairs,
      seasonal-presence: seasonal-presence,
      population-trend: trend,
      last-survey: survey-date,
      surveyor: tx-sender
    })
    (ok true)
  )
)

;; Development Impact Assessment
(define-public (report-development-impact (habitat-id uint) (development-type (string-ascii 40)) (impact-area uint) (severity (string-ascii 15)) (developer principal))
  (let (
    (impact-id (var-get next-impact-id))
    (impact-date (unwrap-panic (get-block-info? time (- block-height u1))))
    (requires-mitigation (or (is-eq severity "high") (is-eq severity "critical")))
  )
    (asserts! (default-to false (map-get? authorized-surveyors tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? protected-habitats habitat-id)) ERR-HABITAT-NOT-FOUND)
    (asserts! (> impact-area u0) ERR-INVALID-INPUT)
    (map-set development-impacts impact-id {
      habitat-id: habitat-id,
      development-type: development-type,
      impact-area: impact-area,
      severity-level: severity,
      developer: developer,
      mitigation-required: requires-mitigation,
      impact-date: impact-date,
      status: "reported"
    })
    (var-set next-impact-id (+ impact-id u1))
    (ok impact-id)
  )
)

(define-public (update-impact-status (impact-id uint) (new-status (string-ascii 20)))
  (let ((impact (unwrap! (map-get? development-impacts impact-id) ERR-INVALID-INPUT)))
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-eq tx-sender (get developer impact))) ERR-NOT-AUTHORIZED)
    (map-set development-impacts impact-id (merge impact {status: new-status}))
    (ok true)
  )
)

;; Conservation Actions
(define-public (create-conservation-action (habitat-id uint) (action-type (string-ascii 40)) (description (string-ascii 150)) (budget uint) (timeline uint) (responsible-party principal))
  (let ((action-id (+ (var-get next-habitat-id) u1000)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? protected-habitats habitat-id)) ERR-HABITAT-NOT-FOUND)
    (asserts! (and (> budget u0) (> timeline u0)) ERR-INVALID-INPUT)
    (map-set conservation-actions action-id {
      habitat-id: habitat-id,
      action-type: action-type,
      description: description,
      budget-allocated: budget,
      timeline-months: timeline,
      responsible-party: responsible-party,
      status: "planned",
      effectiveness-score: u0
    })
    (ok action-id)
  )
)

(define-public (update-action-effectiveness (action-id uint) (effectiveness-score uint))
  (let ((action (unwrap! (map-get? conservation-actions action-id) ERR-INVALID-INPUT)))
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-eq tx-sender (get responsible-party action))) ERR-NOT-AUTHORIZED)
    (asserts! (<= effectiveness-score u100) ERR-INVALID-INPUT)
    (map-set conservation-actions action-id (merge action {effectiveness-score: effectiveness-score}))
    (ok true)
  )
)

;; Read-only Functions
(define-read-only (get-protected-habitat (habitat-id uint))
  (map-get? protected-habitats habitat-id)
)

(define-read-only (get-endangered-species (species-id uint))
  (map-get? endangered-species species-id)
)

(define-read-only (get-habitat-species-data (habitat-id uint) (species-id uint))
  (map-get? habitat-species {habitat-id: habitat-id, species-id: species-id})
)

(define-read-only (get-development-impact (impact-id uint))
  (map-get? development-impacts impact-id)
)

(define-read-only (get-conservation-action (action-id uint))
  (map-get? conservation-actions action-id)
)

(define-read-only (is-authorized-surveyor (surveyor principal))
  (default-to false (map-get? authorized-surveyors surveyor))
)

(define-read-only (is-authorized-developer (developer principal))
  (default-to false (map-get? authorized-developers developer))
)

;; Administrative Functions
(define-public (deactivate-habitat (habitat-id uint))
  (let ((habitat (unwrap! (map-get? protected-habitats habitat-id) ERR-HABITAT-NOT-FOUND)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set protected-habitats habitat-id (merge habitat {active: false}))
    (ok true)
  )
)
