(library (moi-datetime)
  (export date date? date-calendar date-year date-month date-day convert
          leap-year? days-in-month add-days add-months format-date
          utc fixed-offset zone zone-version offset-at to-instant local-date local-time)
  (import (except (chezscheme) date? date-year date-month date-day))

  ;; Calendar dates carry no zone. An instant is an exact POSIX second.
  (define-record-type (civil make-civil date?)
    (fields (immutable calendar date-calendar) (immutable year date-year)
            (immutable month date-month) (immutable day date-day)))
  (define (ensure p msg . values) (unless p (apply error 'datetime msg values)))
  (define (whole? x) (and (integer? x) (exact? x)))
  (define (bounds cal)
    (case cal [(gregorian) '(1 . 9999)] [(jalali) '(1278 . 1479)]
      [else (error 'datetime "expected gregorian or jalali" cal)]))
  (define (check-year cal y)
    (let ([r (bounds cal)])
      (ensure (and (whole? y) (<= (car r) y (cdr r))) "year outside calendar range" cal y)))
  (define (leap-year? cal y)
    (check-year cal y)
    (if (eq? cal 'gregorian)
        (and (zero? (mod y 4)) (or (positive? (mod y 100)) (zero? (mod y 400))))
        (and (memv (mod y 33) '(1 5 9 13 17 22 26 30)) #t)))
  (define (days-in-month cal y m)
    (check-year cal y)
    (ensure (and (whole? m) (<= 1 m 12)) "month outside 1..12" m)
    (if (eq? cal 'gregorian)
        (case m [(2) (if (leap-year? cal y) 29 28)] [(4 6 9 11) 30] [else 31])
        (cond [(<= m 6) 31] [(and (= m 12) (not (leap-year? cal y))) 29] [else 30])))
  (define (date cal y m d)
    (ensure (and (whole? d) (<= 1 d (days-in-month cal y m))) "invalid date" cal y m d)
    (make-civil cal y m d))
  (define (gregorian-start y)
    (let ([n (- y 1)])
      (+ (* 365 n) (div n 4) (- (div n 100)) (div n 400) -719162)))
  ;; Borkowski's continuous 33-year interval only. Anchor 1403-01-01 at
  ;; 2024-03-20. Never extrapolate this cycle to arbitrary centuries.
  (define (jalali-days y)
    (let ([n (- y 1)])
      (+ (* n 365) (* 8 (div n 33))
         (length (filter (lambda (k) (<= k (mod n 33))) '(1 5 9 13 17 22 26 30))))))
  (define anchor (- (+ (gregorian-start 2024) 79) (jalali-days 1403)))
  (define (year-start cal y)
    (if (eq? cal 'gregorian) (gregorian-start y) (+ anchor (jalali-days y))))
  (define (day-index d)
    (let* ([cal (date-calendar d)] [y (date-year d)] [m (date-month d)])
      (+ (year-start cal y) (- (date-day d) 1)
         (if (eq? cal 'gregorian)
             (+ (vector-ref '#(0 31 59 90 120 151 181 212 243 273 304 334) (- m 1))
                (if (and (> m 2) (leap-year? cal y)) 1 0))
             (+ (* 30 (- m 1)) (min 6 (- m 1)))))))
  (define (from-index cal day)
    (let* ([r (bounds cal)] [lo (car r)] [hi (+ (cdr r) 1)])
      (ensure (<= (year-start cal lo) day (- (year-start cal hi) 1))
              "day outside calendar range" day cal)
      (let search ([lo lo] [hi hi])
        (if (= (+ lo 1) hi)
            (let loop ([m 1] [n (- day (year-start cal lo))])
              (let ([len (days-in-month cal lo m)])
                (if (< n len) (make-civil cal lo m (+ n 1)) (loop (+ m 1) (- n len)))))
            (let ([mid (div (+ lo hi) 2)])
              (if (< day (year-start cal mid)) (search lo mid) (search mid hi)))))))
  (define (convert d cal) (from-index cal (day-index d)))
  (define (add-days d n)
    (ensure (whole? n) "expected whole days")
    (from-index (date-calendar d) (+ (day-index d) n)))
  (define (add-months d n)
    (ensure (whole? n) "expected whole months")
    (let* ([cal (date-calendar d)] [i (+ n (date-month d) -1)]
           [y (+ (date-year d) (div i 12))] [m (+ 1 (mod i 12))])
      (date cal y m (min (date-day d) (days-in-month cal y m)))))
  (define months
    '#(#("January" "February" "March" "April" "May" "June" "July" "August" "September" "October" "November" "December")
       #("ژانویه" "فوریه" "مارس" "آوریل" "مه" "ژوئن" "ژوئیه" "اوت" "سپتامبر" "اکتبر" "نوامبر" "دسامبر")
       #("Farvardin" "Ordibehesht" "Khordad" "Tir" "Mordad" "Shahrivar" "Mehr" "Aban" "Azar" "Dey" "Bahman" "Esfand")
       #("فروردین" "اردیبهشت" "خرداد" "تیر" "مرداد" "شهریور" "مهر" "آبان" "آذر" "دی" "بهمن" "اسفند")))
  (define (pad n width)
    (let ([s (number->string n)]) (string-append (make-string (- width (string-length s)) #\0) s)))
  (define format-date
    (case-lambda
      [(d locale) (format-date d locale 'numeric)]
      [(d locale style)
       (ensure (memq locale '(en en-US fa fa-IR)) "unsupported locale" locale)
       (let* ([fa? (memq locale '(fa fa-IR))] [y (date-year d)] [m (date-month d)] [day (date-day d)]
              [i (+ (if fa? 1 0) (if (eq? (date-calendar d) 'jalali) 2 0))]
              [name (vector-ref (vector-ref months i) (- m 1))]
              [s (case style
                   [(numeric) (let ([sep (if fa? "/" "-")])
                               (string-append (pad y 4) sep (pad m 2) sep (pad day 2)))]
                   [(long) (if fa? (format "~a ~a ~a" day name y) (format "~a ~a, ~a" name day y))]
                   [else (error 'datetime "expected long or numeric" style)])])
         (if fa? (list->string
                    (map (lambda (c) (if (char<=? #\0 c #\9)
                          (integer->char (+ #x6c0 (char->integer c))) c)) (string->list s)))
             s))]))

  (define-record-type rules (fields initial transitions))
  (define (fixed-offset seconds)
    (ensure (and (whole? seconds) (< (abs seconds) 86400)) "invalid UTC offset" seconds)
    (make-rules seconds #f))
  (define utc (fixed-offset 0))
  (define zone-version "2026f")
  (define first-second (* 86400 (gregorian-start 1900)))
  (define end-second (* 86400 (gregorian-start 2101)))
  (define (int b i) (bytevector-s32-ref b i (endianness big)))
  (define (instant b i) (bytevector-s64-ref b (* 12 i) (endianness big)))
  (define (offset b i) (int b (+ 8 (* 12 i))))
  ;; The reviewed package asset is a sequence of length-prefixed zone tables.
  ;; Retain only the requested table. A zone is immutable and safe to share.
  (define (zone b name)
    (define len (bytevector-length b))
    (define wanted (string->utf8 name))
    (define (same? i n)
      (and (= n (bytevector-length wanted))
           (let loop ([j 0])
             (or (= j n) (and (= (bytevector-u8-ref b (+ i j)) (bytevector-u8-ref wanted j))
                              (loop (+ j 1)))))))
    (ensure (and (>= len 9) (same-header? b)) "unexpected zone database version")
    (let loop ([i 9])
      (when (= i len) (error 'datetime "unknown IANA time zone" name))
      (let* ([n (bytevector-u8-ref b i)] [p (+ i 1 n)] [count (int b (+ p 4))]
             [start (+ p 8)] [end (+ start (* count 12))])
        (ensure (and (positive? n) (<= 0 count 4096) (<= end len)) "invalid zone data")
        (if (not (same? (+ i 1) n)) (loop end)
            (let ([table (make-bytevector (* count 12))])
              (bytevector-copy! b start table 0 (* count 12))
              (ensure (< (abs (int b p)) 86400) "invalid initial offset")
              (do ([j 0 (+ j 1)]) ((= j count))
                (ensure (and (< (abs (offset table j)) 86400)
                             (or (zero? j) (< (instant table (- j 1)) (instant table j))))
                        "invalid transition"))
              (make-rules (int b p) table))))))
  (define (same-header? b)
    (let ([header (make-bytevector 9)])
      (bytevector-copy! b 0 header 0 9)
      (bytevector=? header (string->utf8 (string-append "MTZ1" zone-version)))))
  ;; Return the index just after the last transition at or before t.
  (define (upper b t)
    (let search ([lo 0] [hi (div (bytevector-length b) 12)])
      (if (= lo hi) lo
          (let ([mid (div (+ lo hi) 2)])
            (if (< t (instant b mid)) (search lo mid) (search (+ mid 1) hi))))))
  (define (offset-at z t)
    (ensure (whole? t) "expected integer POSIX seconds")
    (let ([b (rules-transitions z)])
      (if b
          (begin
            (ensure (and (<= first-second t) (< t end-second)) "zone supports 1900 through 2100 UTC" t)
            (let ([i (upper b t)]) (if (zero? i) (rules-initial z) (offset b (- i 1)))))
          (rules-initial z))))
  (define (local-date z t cal) (from-index cal (div (+ t (offset-at z t)) 86400)))
  (define (local-time z t)
    (let ([s (mod (+ t (offset-at z t)) 86400)])
      (list (div s 3600) (mod (div s 60) 60) (mod s 60))))
  (define to-instant
    (case-lambda
      [(z d h m s) (to-instant z d h m s 'reject)]
      [(z d h m s policy)
       (ensure (and (for-all whole? (list h m s)) (<= 0 h 23) (<= 0 m 59) (<= 0 s 59))
               "invalid local time" h m s)
       (ensure (memq policy '(reject earlier later)) "expected reject, earlier or later")
       (let ([wall (+ (* 86400 (day-index d)) (* 3600 h) (* 60 m) s)] [b (rules-transitions z)])
         (if (not b) (- wall (rules-initial z))
             ;; Only nearby offsets can round-trip to this local wall time.
             (let* ([lo (max first-second (- wall 86400))] [hi (min (- end-second 1) (+ wall 86400))])
               (ensure (<= lo hi) "outside zone data range")
               (let loop ([i (upper b lo)] [off (offset-at z lo)] [candidates '()])
                 (let* ([t (- wall off)]
                        [cs (if (and (<= lo t hi) (= off (offset-at z t)) (not (memv t candidates)))
                                (cons t candidates) candidates)])
                   (cond
                     [(< i (upper b hi)) (loop (+ i 1) (offset b i) cs)]
                     [(null? cs) (error 'datetime "skipped local time or outside zone data" d h m s)]
                     [(null? (cdr cs)) (car cs)]
                     [(eq? policy 'earlier) (apply min cs)]
                     [(eq? policy 'later) (apply max cs)]
                     [else (error 'datetime "ambiguous local time, choose earlier or later" d h m s)]))))))])))
