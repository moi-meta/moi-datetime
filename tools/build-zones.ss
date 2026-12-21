;; Consume zdump -i (LC_ALL=C), in sorted order. See README for the recipe.
(import (chezscheme) (prefix (moi-datetime) dt/))
(define source (open-input-file (cadr (command-line))))
(define dest (open-file-output-port (caddr (command-line)) (file-options no-fail)))
(define (parts s sep)
  (let loop ([i 0] [a 0])
    (cond [(= i (string-length s)) (list (substring s a i))]
          [(char=? sep (string-ref s i)) (cons (substring s a i) (loop (+ i 1) (+ i 1)))]
          [else (loop (+ i 1) a)])))
(define (seconds s)
  (let ([fields (map string->number (parts s #\:))])
    (apply + (map * fields (list-head '(3600 60 1) (length fields))))))
(define (offset s)
  (define (part i)
    (if (< i (string-length s)) (string->number (substring s i (+ i 2))) 0))
  (* (if (char=? (string-ref s 0) #\-) -1 1)
     (+ (* 3600 (part 1)) (* 60 (part 3)) (part 5))))
(define (instant ds ts off)
  (+ (- (seconds ts) off)
     (dt/to-instant dt/utc (apply dt/date 'gregorian (map string->number (parts ds #\-))) 0 0 0)))
(define (num n k)
  (let ([b (make-bytevector k)])
    (bytevector-sint-set! b 0 n (endianness big) k)
    (put-bytevector dest b)))
(define (write-zone name start changes)
  (let ([bytes (string->utf8 name)])
    (put-u8 dest (bytevector-length bytes))
    (put-bytevector dest bytes)
    (num start 4)
    (num (length changes) 4)
    (for-each (lambda (item) (num (car item) 8) (num (cdr item) 4)) (reverse changes))))
(unless (equal? (get-line source) (string-append "# version " dt/zone-version))
  (error 'build-zones "check version"))
(put-bytevector dest (string->utf8 (string-append "MTZ1" dt/zone-version)))
(let loop ([name #f] [start #f] [changes '()])
  (let ([s (get-line source)])
    (cond [(eof-object? s) (write-zone name start changes)]
          [(string=? s "") (loop name start changes)]
          [(char=? (string-ref s 0) #\T)
           (when name (write-zone name start changes))
           (loop (substring s 4 (- (string-length s) 1)) #f '())]
          [else
           (let* ([cells (parts s #\tab)] [off (offset (caddr cells))])
             (cond [(not start) (loop name off '())]
                   [(= off (if (null? changes) start (cdar changes))) (loop name start changes)]
                   [else (loop name start (cons (cons (instant (car cells) (cadr cells) off) off) changes))]))])))
(close-port dest)
(close-port source)
