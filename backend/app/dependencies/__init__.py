"""
FastAPI dependencies for authentication, database access, and request context.
"""

from typing import Optional
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials

from app.db.supabase import get_supabase_client, get_supabase_service_client
from app.utils.jwt import (
    decode_token,
    decode_supabase_token_to_claims,
    get_family_unit_id,
    TokenClaims
)
from app.config import get_settings
from supabase import Client
from jose import JWTError


security = HTTPBearer(auto_error=False)


def _ensure_credentials(
    credentials: Optional[HTTPAuthorizationCredentials],
    status_code: int
) -> HTTPAuthorizationCredentials:
    """Ensure credentials exist, raising the provided status otherwise."""
    if credentials is None:
        raise HTTPException(
            status_code=status_code,
            detail="Not authenticated",
            headers={"WWW-Authenticate": "Bearer"},
        )
    return credentials


async def _resolve_user_from_credentials(
    credentials: HTTPAuthorizationCredentials
) -> TokenClaims:
    """Decode JWT (custom or Supabase) into TokenClaims."""
    token = credentials.credentials

    # Try custom JWT first
    try:
        claims = decode_token(token, expected_type="access")
        return TokenClaims(**claims)
    except (JWTError, ValueError, Exception):
        pass

    # Try Supabase JWT
    token_claims = decode_supabase_token_to_claims(token)

    family_id = await get_family_unit_id(token_claims.sub)
    if family_id:
        token_claims.family_unit_id = family_id

    return token_claims


async def get_current_user(
    credentials: HTTPAuthorizationCredentials = Depends(security)
) -> TokenClaims:
    """
    Dependency to get current authenticated user from JWT token.
    Supports both custom JWT tokens and Supabase JWT tokens.

    Args:
        credentials: HTTP Bearer token credentials

    Returns:
        TokenClaims with user information

    Raises:
        HTTPException: If token is invalid or expired
    """
    credentials = _ensure_credentials(
        credentials, status.HTTP_401_UNAUTHORIZED
    )
    try:
        return await _resolve_user_from_credentials(credentials)
    except Exception as e:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail=f"Invalid or expired token: {str(e)}",
            headers={"WWW-Authenticate": "Bearer"},
        )


async def get_current_user_forbidden(
    credentials: HTTPAuthorizationCredentials = Depends(security)
) -> TokenClaims:
    """
    Same as get_current_user but returns 403 when credentials are missing.
    Useful for endpoints that want to mask existence when unauthenticated.
    """
    credentials = _ensure_credentials(
        credentials, status.HTTP_403_FORBIDDEN
    )
    try:
        return await _resolve_user_from_credentials(credentials)
    except Exception as e:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail=f"Invalid or expired token: {str(e)}",
            headers={"WWW-Authenticate": "Bearer"},
        )


async def get_current_user_model(
    credentials: HTTPAuthorizationCredentials = Depends(security)
):
    """
    Dependency to get current authenticated user as CurrentUser model.
    Supports both custom JWT tokens and Supabase JWT tokens.

    This is a convenience dependency for endpoints that prefer CurrentUser over TokenClaims.

    Args:
        credentials: HTTP Bearer token credentials

    Returns:
        CurrentUser model with user information

    Raises:
        HTTPException: If token is invalid or expired
    """
    from app.models.user import CurrentUser

    # Use get_current_user to handle both token types
    token_claims = await get_current_user(credentials)
    return CurrentUser.from_token_claims(token_claims)


def get_db() -> Client:
    """
    Dependency to get Supabase client.

    Returns:
        Supabase client instance
    """
    return get_supabase_client()


def get_service_db() -> Client:
    """
    Dependency to get Supabase service client (bypasses RLS).

    Returns:
        Supabase service client instance
    """
    return get_supabase_service_client()
