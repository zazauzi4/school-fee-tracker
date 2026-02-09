;; School Fee Tracker - Transparent School Fee Payment System
;; This contract enables parents to track how their school fees are spent by educational institutions
;;
;; Main features:
;; - Student registration and payment tracking
;; - Fee payment processing with categorization
;; - School expense recording with detailed categories
;; - Transparent allocation reports
;; - Refund request and approval system
;; - Complete audit trail for all transactions

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-STUDENT-NOT-FOUND (err u101))
(define-constant ERR-PAYMENT-NOT-FOUND (err u102))
(define-constant ERR-EXPENSE-NOT-FOUND (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-INVALID-AMOUNT (err u105))
(define-constant ERR-STUDENT-ALREADY-EXISTS (err u106))
(define-constant ERR-CATEGORY-NOT-FOUND (err u107))
(define-constant ERR-REFUND-NOT-FOUND (err u108))
(define-constant ERR-REFUND-ALREADY-PROCESSED (err u109))
(define-constant ERR-INVALID-STATUS (err u110))
(define-constant ERR-SCHOOL-NOT-INITIALIZED (err u111))
(define-constant ERR-SCHOOL-ALREADY-INITIALIZED (err u112))

;; Data Variables
(define-data-var school-admin principal CONTRACT-OWNER)
(define-data-var school-initialized bool false)
(define-data-var total-students uint u0)
(define-data-var total-payments uint u0)
(define-data-var total-expenses uint u0)
(define-data-var total-refunds uint u0)
(define-data-var total-collected uint u0)
(define-data-var total-spent uint u0)
(define-data-var school-name (string-ascii 100) "")

;; Data Maps

;; Student records with payment information
(define-map students
    { student-id: uint }
    {
        parent-address: principal,
        student-name: (string-ascii 100),
        total-fees-due: uint,
        total-paid: uint,
        balance: uint,
        is-active: bool,
        registration-block: uint
    }
)

;; Individual payment records
(define-map payments
    { payment-id: uint }
    {
        student-id: uint,
        payer: principal,
        amount: uint,
        category: (string-ascii 50),
        payment-block: uint,
        description: (string-ascii 200)
    }
)

;; School expense records
(define-map expenses
    { expense-id: uint }
    {
        amount: uint,
        category: (string-ascii 50),
        description: (string-ascii 200),
        recorded-by: principal,
        expense-block: uint
    }
)

;; Expense categories with total amounts
(define-map expense-categories
    { category: (string-ascii 50) }
    {
        total-allocated: uint,
        description: (string-ascii 200),
        is-active: bool
    }
)

;; Refund requests
(define-map refund-requests
    { refund-id: uint }
    {
        student-id: uint,
        requester: principal,
        amount: uint,
        reason: (string-ascii 200),
        status: (string-ascii 20),
        request-block: uint,
        processed-block: (optional uint)
    }
)

;; Track payment IDs by student for history
(define-map student-payment-ids
    { student-id: uint, payment-index: uint }
    { payment-id: uint }
)

(define-map student-payment-counts
    { student-id: uint }
    { count: uint }
)

;; Helper function to check if caller is school admin
(define-private (is-school-admin)
    (is-eq tx-sender (var-get school-admin))
)

;; Initialize school with admin and name
(define-public (initialize-school (name (string-ascii 100)))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (not (var-get school-initialized)) ERR-SCHOOL-ALREADY-INITIALIZED)
        (var-set school-name name)
        (var-set school-initialized true)
        (ok true)
    )
)

;; Register a new student
(define-public (register-student (student-id uint) (student-name (string-ascii 100)) (total-fees uint))
    (begin
        (asserts! (var-get school-initialized) ERR-SCHOOL-NOT-INITIALIZED)
        (asserts! (is-school-admin) ERR-NOT-AUTHORIZED)
        (asserts! (> total-fees u0) ERR-INVALID-AMOUNT)
        (asserts! (is-none (map-get? students { student-id: student-id })) ERR-STUDENT-ALREADY-EXISTS)
        
        (map-set students
            { student-id: student-id }
            {
                parent-address: tx-sender,
                student-name: student-name,
                total-fees-due: total-fees,
                total-paid: u0,
                balance: total-fees,
                is-active: true,
                registration-block: stacks-block-height
            }
        )
        
        (var-set total-students (+ (var-get total-students) u1))
        (ok student-id)
    )
)

;; Make a fee payment
(define-public (make-payment (student-id uint) (amount uint) (category (string-ascii 50)))
    (let
        (
            (student (unwrap! (map-get? students { student-id: student-id }) ERR-STUDENT-NOT-FOUND))
            (payment-id (+ (var-get total-payments) u1))
            (payment-count (default-to u0 (get count (map-get? student-payment-counts { student-id: student-id }))))
        )
        (asserts! (var-get school-initialized) ERR-SCHOOL-NOT-INITIALIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (get is-active student) ERR-STUDENT-NOT-FOUND)
        
        ;; Record payment
        (map-set payments
            { payment-id: payment-id }
            {
                student-id: student-id,
                payer: tx-sender,
                amount: amount,
                category: category,
                payment-block: stacks-block-height,
                description: "Fee payment"
            }
        )
        
        ;; Update student balance
        (map-set students
            { student-id: student-id }
            (merge student {
                total-paid: (+ (get total-paid student) amount),
                balance: (if (>= (get balance student) amount)
                    (- (get balance student) amount)
                    u0
                )
            })
        )
        
        ;; Track payment ID for student
        (map-set student-payment-ids
            { student-id: student-id, payment-index: payment-count }
            { payment-id: payment-id }
        )
        
        (map-set student-payment-counts
            { student-id: student-id }
            { count: (+ payment-count u1) }
        )
        
        ;; Update totals
        (var-set total-payments payment-id)
        (var-set total-collected (+ (var-get total-collected) amount))
        
        (ok payment-id)
    )
)

;; Record a school expense
(define-public (record-expense (amount uint) (category (string-ascii 50)) (description (string-ascii 200)))
    (let
        (
            (expense-id (+ (var-get total-expenses) u1))
            (category-data (default-to 
                { total-allocated: u0, description: "", is-active: true }
                (map-get? expense-categories { category: category })
            ))
        )
        (asserts! (var-get school-initialized) ERR-SCHOOL-NOT-INITIALIZED)
        (asserts! (is-school-admin) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        
        ;; Record expense
        (map-set expenses
            { expense-id: expense-id }
            {
                amount: amount,
                category: category,
                description: description,
                recorded-by: tx-sender,
                expense-block: stacks-block-height
            }
        )
        
        ;; Update category total
        (map-set expense-categories
            { category: category }
            (merge category-data {
                total-allocated: (+ (get total-allocated category-data) amount)
            })
        )
        
        ;; Update totals
        (var-set total-expenses expense-id)
        (var-set total-spent (+ (var-get total-spent) amount))
        
        (ok expense-id)
    )
)

;; Add or update an expense category
(define-public (add-expense-category (category (string-ascii 50)) (description (string-ascii 200)))
    (begin
        (asserts! (var-get school-initialized) ERR-SCHOOL-NOT-INITIALIZED)
        (asserts! (is-school-admin) ERR-NOT-AUTHORIZED)
        
        (map-set expense-categories
            { category: category }
            {
                total-allocated: u0,
                description: description,
                is-active: true
            }
        )
        
        (ok true)
    )
)

;; Request a refund
(define-public (request-refund (student-id uint) (amount uint) (reason (string-ascii 200)))
    (let
        (
            (student (unwrap! (map-get? students { student-id: student-id }) ERR-STUDENT-NOT-FOUND))
            (refund-id (+ (var-get total-refunds) u1))
        )
        (asserts! (var-get school-initialized) ERR-SCHOOL-NOT-INITIALIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (>= (get total-paid student) amount) ERR-INSUFFICIENT-BALANCE)
        
        (map-set refund-requests
            { refund-id: refund-id }
            {
                student-id: student-id,
                requester: tx-sender,
                amount: amount,
                reason: reason,
                status: "pending",
                request-block: stacks-block-height,
                processed-block: none
            }
        )
        
        (var-set total-refunds refund-id)
        (ok refund-id)
    )
)

;; Approve and process a refund
(define-public (approve-refund (refund-id uint))
    (let
        (
            (refund (unwrap! (map-get? refund-requests { refund-id: refund-id }) ERR-REFUND-NOT-FOUND))
            (student (unwrap! (map-get? students { student-id: (get student-id refund) }) ERR-STUDENT-NOT-FOUND))
        )
        (asserts! (var-get school-initialized) ERR-SCHOOL-NOT-INITIALIZED)
        (asserts! (is-school-admin) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status refund) "pending") ERR-REFUND-ALREADY-PROCESSED)
        (asserts! (>= (get total-paid student) (get amount refund)) ERR-INSUFFICIENT-BALANCE)
        
        ;; Update refund status
        (map-set refund-requests
            { refund-id: refund-id }
            (merge refund {
                status: "approved",
                processed-block: (some stacks-block-height)
            })
        )
        
        ;; Update student balance
        (map-set students
            { student-id: (get student-id refund) }
            (merge student {
                total-paid: (- (get total-paid student) (get amount refund)),
                balance: (+ (get balance student) (get amount refund))
            })
        )
        
        ;; Update total collected
        (var-set total-collected (- (var-get total-collected) (get amount refund)))
        
        (ok true)
    )
)

;; Deny a refund request
(define-public (deny-refund (refund-id uint) (reason (string-ascii 200)))
    (let
        (
            (refund (unwrap! (map-get? refund-requests { refund-id: refund-id }) ERR-REFUND-NOT-FOUND))
        )
        (asserts! (var-get school-initialized) ERR-SCHOOL-NOT-INITIALIZED)
        (asserts! (is-school-admin) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status refund) "pending") ERR-REFUND-ALREADY-PROCESSED)
        
        (map-set refund-requests
            { refund-id: refund-id }
            (merge refund {
                status: "denied",
                processed-block: (some stacks-block-height)
            })
        )
        
        (ok true)
    )
)

;; Update student status (activate/deactivate)
(define-public (update-student-status (student-id uint) (is-active bool))
    (let
        (
            (student (unwrap! (map-get? students { student-id: student-id }) ERR-STUDENT-NOT-FOUND))
        )
        (asserts! (var-get school-initialized) ERR-SCHOOL-NOT-INITIALIZED)
        (asserts! (is-school-admin) ERR-NOT-AUTHORIZED)
        
        (map-set students
            { student-id: student-id }
            (merge student { is-active: is-active })
        )
        
        (ok true)
    )
)

;; Update school admin
(define-public (update-school-admin (new-admin principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (var-set school-admin new-admin)
        (ok true)
    )
)

;; Read-only functions

;; Get student information
(define-read-only (get-student-info (student-id uint))
    (map-get? students { student-id: student-id })
)

;; Get payment details
(define-read-only (get-payment-details (payment-id uint))
    (map-get? payments { payment-id: payment-id })
)

;; Get expense details
(define-read-only (get-expense-details (expense-id uint))
    (map-get? expenses { expense-id: expense-id })
)

;; Get refund request details
(define-read-only (get-refund-details (refund-id uint))
    (map-get? refund-requests { refund-id: refund-id })
)

;; Get expense category information
(define-read-only (get-category-info (category (string-ascii 50)))
    (map-get? expense-categories { category: category })
)

;; Get total fees collected
(define-read-only (get-total-collected)
    (ok (var-get total-collected))
)

;; Get total amount spent
(define-read-only (get-total-spent)
    (ok (var-get total-spent))
)

;; Get net balance (collected - spent)
(define-read-only (get-net-balance)
    (ok (- (var-get total-collected) (var-get total-spent)))
)

;; Get total number of students
(define-read-only (get-total-students)
    (ok (var-get total-students))
)

;; Get total number of payments
(define-read-only (get-total-payments)
    (ok (var-get total-payments))
)

;; Get total number of expenses
(define-read-only (get-total-expenses)
    (ok (var-get total-expenses))
)

;; Get school admin address
(define-read-only (get-school-admin)
    (ok (var-get school-admin))
)

;; Get school name
(define-read-only (get-school-name)
    (ok (var-get school-name))
)

;; Check if school is initialized
(define-read-only (is-initialized)
    (ok (var-get school-initialized))
)

;; Get allocation report for a category
(define-read-only (get-allocation-report (category (string-ascii 50)))
    (let
        (
            (category-info (unwrap! (map-get? expense-categories { category: category }) ERR-CATEGORY-NOT-FOUND))
            (total-spent-amount (var-get total-spent))
        )
        (ok {
            category: category,
            total-allocated: (get total-allocated category-info),
            percentage: (if (> total-spent-amount u0)
                (/ (* (get total-allocated category-info) u10000) total-spent-amount)
                u0
            )
        })
    )
)

;; Verify if a payment exists and belongs to a student
(define-read-only (verify-payment (payment-id uint) (student-id uint))
    (match (map-get? payments { payment-id: payment-id })
        payment (ok (is-eq (get student-id payment) student-id))
        (ok false)
    )
)

;; Get student payment count
(define-read-only (get-student-payment-count (student-id uint))
    (ok (default-to u0 (get count (map-get? student-payment-counts { student-id: student-id }))))
)

;; Get specific payment ID from student's payment history
(define-read-only (get-student-payment-id (student-id uint) (payment-index uint))
    (map-get? student-payment-ids { student-id: student-id, payment-index: payment-index })
)

;; Calculate percentage of fees paid by student
(define-read-only (get-student-payment-percentage (student-id uint))
    (match (map-get? students { student-id: student-id })
        student (ok (if (> (get total-fees-due student) u0)
            (/ (* (get total-paid student) u10000) (get total-fees-due student))
            u0
        ))
        ERR-STUDENT-NOT-FOUND
    )
)

;; Get outstanding balance for student
(define-read-only (get-student-balance (student-id uint))
    (match (map-get? students { student-id: student-id })
        student (ok (get balance student))
        ERR-STUDENT-NOT-FOUND
    )
)

;; Check if student account is in good standing (fully paid)
(define-read-only (is-student-paid-in-full (student-id uint))
    (match (map-get? students { student-id: student-id })
        student (ok (is-eq (get balance student) u0))
        ERR-STUDENT-NOT-FOUND
    )
)

;; title: school-fee-tracker
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

