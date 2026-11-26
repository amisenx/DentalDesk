package ir.dentaldesk.backup.web;

import ir.dentaldesk.backup.service.BackupMaintenanceGate;
import ir.dentaldesk.exception.ExceptionResponse;
import tools.jackson.databind.ObjectMapper;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;

@Component
@RequiredArgsConstructor
public class BackupMaintenanceFilter extends OncePerRequestFilter {

    private final BackupMaintenanceGate gate;
    private final ObjectMapper objectMapper;

    @Override
    protected void doFilterInternal(
            HttpServletRequest request,
            HttpServletResponse response,
            FilterChain filterChain
    ) throws ServletException, IOException {
        String uri = request.getRequestURI();
        if (gate.isBlocked() && uri != null && !uri.startsWith("/api/backup")) {
            response.setStatus(HttpServletResponse.SC_SERVICE_UNAVAILABLE);
            response.setContentType(MediaType.APPLICATION_JSON_VALUE);
            objectMapper.writeValue(response.getOutputStream(), new ExceptionResponse(
                    "backup.busy",
                    "بازیابی نسخه پشتیبان در حال انجام است",
                    503,
                    uri,
                    System.currentTimeMillis(),
                    null
            ));
            return;
        }
        filterChain.doFilter(request, response);
    }
}
