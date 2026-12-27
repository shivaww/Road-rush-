import os
import httpx


SUPABASE_URL = os.environ.get("SUPABASE_URL", "").rstrip("/")
SUPABASE_PUBLISHABLE_KEY = os.environ.get("SUPABASE_PUBLISHABLE_KEY", "")
SUPABASE_SECRET_KEY = os.environ.get("SUPABASE_SECRET_KEY", "")


async def verify_user_token(token: str) -> dict | None:
    """Verify a Supabase JWT via GET /auth/v1/user. Never logs tokens."""
    if not SUPABASE_URL:
        # Localhost simulation / dev mode when Supabase env vars are not configured
        return {"id": "local-guest", "name": "Driver"}
    if not token:
        return None
    headers = {
        "apikey": SUPABASE_PUBLISHABLE_KEY,
        "Authorization": f"Bearer {token}",
    }
    try:
        async with httpx.AsyncClient(timeout=8.0) as client:
            resp = await client.get(f"{SUPABASE_URL}/auth/v1/user", headers=headers)
            if resp.status_code == 200:
                return resp.json()
    except httpx.HTTPError:
        return None
    return None


async def delete_supabase_user(user_id: str) -> bool:
    """Delete a user account from Supabase Auth using the secret key."""
    if not SUPABASE_URL or not SUPABASE_SECRET_KEY or not user_id:
        return False
    headers = {
        "apikey": SUPABASE_SECRET_KEY,
        "Authorization": f"Bearer {SUPABASE_SECRET_KEY}",
    }
    try:
        async with httpx.AsyncClient(timeout=10.0) as client:
            resp = await client.delete(
                f"{SUPABASE_URL}/auth/v1/admin/users/{user_id}", headers=headers
            )
            return resp.status_code in (200, 204)
    except httpx.HTTPError:
        return False
