package com.example.kiostep.common;

import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.server.ResponseStatusException;

/** 잘못된 요청을 400 + 메시지로 돌려준다. */
@RestControllerAdvice
public class ApiExceptionHandler {

    @ExceptionHandler(IllegalArgumentException.class)
    public ResponseEntity<Map<String, String>> handleBadRequest(IllegalArgumentException e) {
        return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                .body(Map.of("message", e.getMessage()));
    }

    /** 409(아이디 중복)·401(로그인 실패)처럼 상태 코드가 정해진 오류. */
    @ExceptionHandler(ResponseStatusException.class)
    public ResponseEntity<Map<String, String>> handleStatus(ResponseStatusException e) {
        String msg = e.getReason() != null ? e.getReason() : "요청을 처리하지 못했습니다.";
        return ResponseEntity.status(e.getStatusCode()).body(Map.of("message", msg));
    }

    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<Map<String, String>> handleValidation(MethodArgumentNotValidException e) {
        // 한글 안내문을 직접 적은 항목은 그대로, 기본 영문 메시지는 필드명을 붙여 보낸다.
        String msg = e.getBindingResult().getFieldErrors().stream()
                .findFirst()
                .map(f -> {
                    String m = f.getDefaultMessage();
                    boolean korean = m != null && m.chars().anyMatch(c -> c >= 0xAC00 && c <= 0xD7A3);
                    return korean ? m : f.getField() + " " + m;
                })
                .orElse("입력값이 올바르지 않습니다.");
        return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(Map.of("message", msg));
    }
}
