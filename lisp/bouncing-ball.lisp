;;;; A yellow ball bouncing in random directions.
;;;; Uses SBCL's built-in foreign function interface to call SDL2 directly,
;;;; so no extra Lisp libraries are needed.
;;;;
;;;; Run with:  sbcl --script bouncing-ball.lisp

(load-shared-object "/opt/homebrew/lib/libSDL2.dylib")

;;; Window and ball settings
(defconstant +width+ 800)
(defconstant +height+ 600)
(defparameter *radius* 25.0)
(defparameter *speed* 300.0) ; pixels per second

;;; SDL constants
(defconstant +sdl-init-video+ #x20)
(defconstant +sdl-windowpos-centered+ #x2FFF0000)
(defconstant +sdl-window-shown+ #x4)
(defconstant +sdl-renderer-accelerated+ #x2)
(defconstant +sdl-renderer-presentvsync+ #x4)
(defconstant +sdl-quit+ #x100)
(defconstant +sdl-keydown+ #x300)
(defconstant +sdlk-escape+ 27)

;;; SDL functions
(define-alien-routine "SDL_Init" int (flags unsigned-int))
(define-alien-routine "SDL_Quit" void)
(define-alien-routine "SDL_GetError" c-string)
(define-alien-routine "SDL_CreateWindow" system-area-pointer
  (title c-string) (x int) (y int) (w int) (h int) (flags unsigned-int))
(define-alien-routine "SDL_DestroyWindow" void (window system-area-pointer))
(define-alien-routine "SDL_CreateRenderer" system-area-pointer
  (window system-area-pointer) (index int) (flags unsigned-int))
(define-alien-routine "SDL_DestroyRenderer" void (renderer system-area-pointer))
(define-alien-routine "SDL_SetRenderDrawColor" int
  (renderer system-area-pointer)
  (r unsigned-char) (g unsigned-char) (b unsigned-char) (a unsigned-char))
(define-alien-routine "SDL_RenderClear" int (renderer system-area-pointer))
(define-alien-routine "SDL_RenderDrawLine" int
  (renderer system-area-pointer) (x1 int) (y1 int) (x2 int) (y2 int))
(define-alien-routine "SDL_RenderPresent" void (renderer system-area-pointer))
(define-alien-routine "SDL_PollEvent" int (event system-area-pointer))
(define-alien-routine "SDL_GetTicks" unsigned-int)

;;; Ball state
(defstruct ball x y vx vy)

(defun random-velocity ()
  (let ((angle (random (* 2 pi))))
    (values (* *speed* (cos angle)) (* *speed* (sin angle)))))

(defun bounce (ball)
  "When the ball hits a wall, send it off in a new random direction
that points away from that wall."
  (let* ((max-x (- (/ +width+ 2.0) *radius*))
         (max-y (- (/ +height+ 2.0) *radius*))
         (x (ball-x ball))
         (y (ball-y ball))
         (hit-x (>= (abs x) max-x))
         (hit-y (>= (abs y) max-y)))
    (when (or hit-x hit-y)
      (setf (ball-x ball) (max (- max-x) (min max-x x))
            (ball-y ball) (max (- max-y) (min max-y y)))
      (multiple-value-bind (rx ry) (random-velocity)
        (setf (ball-vx ball) (if hit-x (* (- (signum x)) (abs rx)) rx)
              (ball-vy ball) (if hit-y (* (- (signum y)) (abs ry)) ry))))))

(defun step-ball (ball dt)
  (incf (ball-x ball) (* (ball-vx ball) dt))
  (incf (ball-y ball) (* (ball-vy ball) dt))
  (bounce ball))

(defun draw-filled-circle (renderer cx cy r)
  "Draw a filled circle as a stack of horizontal lines."
  (let ((ri (round r)))
    (loop for dy from (- ri) to ri
          for half = (round (sqrt (max 0 (- (* r r) (* dy dy)))))
          do (sdl-renderdrawline renderer
                                 (- cx half) (+ cy dy)
                                 (+ cx half) (+ cy dy)))))

(defun draw (renderer ball)
  (sdl-setrenderdrawcolor renderer 0 0 0 255) ; black background
  (sdl-renderclear renderer)
  (sdl-setrenderdrawcolor renderer 255 255 0 255) ; yellow ball
  ;; Ball coordinates are centred on the window; SDL's origin is top-left,
  ;; and its y axis points down.
  (draw-filled-circle renderer
                      (round (+ (/ +width+ 2) (ball-x ball)))
                      (round (- (/ +height+ 2) (ball-y ball)))
                      *radius*)
  (sdl-renderpresent renderer))

(defun quit-requested-p (event)
  "Process pending events; return true if the window was closed or Esc pressed."
  (loop while (plusp (sdl-pollevent event))
        for type = (sb-sys:sap-ref-32 event 0)
        thereis (or (= type +sdl-quit+)
                    (and (= type +sdl-keydown+)
                         ;; keysym.sym sits at byte 20 of SDL_KeyboardEvent
                         (= (sb-sys:signed-sap-ref-32 event 20) +sdlk-escape+)))))

(defun main ()
  (setf *random-state* (make-random-state t))
  (unless (zerop (sdl-init +sdl-init-video+))
    (error "SDL_Init failed: ~a" (sdl-geterror)))
  (let* ((window (sdl-createwindow "Bouncing Ball"
                                   +sdl-windowpos-centered+ +sdl-windowpos-centered+
                                   +width+ +height+ +sdl-window-shown+))
         (renderer (sdl-createrenderer window -1
                                       (logior +sdl-renderer-accelerated+
                                               +sdl-renderer-presentvsync+)))
         (ball (multiple-value-bind (vx vy) (random-velocity)
                 (make-ball :x 0.0 :y 0.0 :vx vx :vy vy))))
    (with-alien ((event (array unsigned-char 64)))
      (let ((event-ptr (alien-sap event))
            (last (sdl-getticks)))
        (unwind-protect
             (loop until (quit-requested-p event-ptr)
                   do (let* ((now (sdl-getticks))
                             ;; cap dt so a stalled frame doesn't teleport the ball
                             (dt (min 0.05 (/ (- now last) 1000.0))))
                        (setf last now)
                        (step-ball ball dt)
                        (draw renderer ball)))
          (sdl-destroyrenderer renderer)
          (sdl-destroywindow window)
          (sdl-quit))))))

;; macOS graphics code can raise floating-point traps that SBCL would
;; otherwise treat as errors, so mask them while SDL is running.
(sb-int:with-float-traps-masked (:invalid :divide-by-zero :overflow :inexact)
  (main))
