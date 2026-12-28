package com.mealmatrix.security;

import com.mealmatrix.entity.AuthSession;
import com.mealmatrix.repository.AuthSessionRepository;
import io.jsonwebtoken.Claims;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

/**
 * Validates JWT signature, expiration, AND server-side session revocation
 * so logout immediately invalidates tokens.
 */
@Component
public class JwtAuthenticationFilter extends OncePerRequestFilter {
    private final JwtService jwtService;
    private final AuthSessionRepository sessionRepository;

    public JwtAuthenticationFilter(JwtService jwtService, AuthSessionRepository sessionRepository) {
        this.jwtService = jwtService;
        this.sessionRepository = sessionRepository;
    }

    @Override
    protected void doFilterInternal(
        HttpServletRequest request,
        HttpServletResponse response,
        FilterChain filterChain
    ) throws ServletException, IOException {
        String header = request.getHeader("Authorization");
        if (header != null && header.startsWith("Bearer ")) {
            String token = header.substring(7).trim();
            try {
                Claims claims = jwtService.parse(token);
                String tokenId = claims.getId();
                String userId = claims.getSubject();
                String role = claims.get("role", String.class);

                Optional<AuthSession> sessionOpt = sessionRepository.findByTokenId(tokenId);
                if (sessionOpt.isPresent()) {
                    AuthSession session = sessionOpt.get();
                    if (!session.revoked && session.expiresAt.isAfter(Instant.now())) {
                        var auth = new UsernamePasswordAuthenticationToken(
                            userId,
                            tokenId,
                            List.of(new SimpleGrantedAuthority("ROLE_" + role))
                        );
                        SecurityContextHolder.getContext().setAuthentication(auth);
                    }
                }
            } catch (Exception ignored) {
                SecurityContextHolder.clearContext();
            }
        }
        filterChain.doFilter(request, response);
    }
}
