# Frontend

Owned by the frontend group, who choose the tools inside this folder (HTML, CSS, TypeScript, JavaScript).

What the frontend needs from the backend:

- **The API contract:** `docs/Smart_Water_API_Contract_v1_draft.pdf`. If you need a change, open a pull request
  on the contract first and get the backend group to approve it.
- **The live API while developing:** start the backend, then open http://localhost:8000/docs to try every endpoint.
- **Base address:** put it in `.env` (copy `.env.example`), never hard-code it:
  `API_URL=http://localhost:8000/api/v1`
- **Errors** always look like `{"error": {"code": "...", "message": "...", "field": null}}`. Show `message`; decide what to do from `code`.
- **Login:** send `Authorization: Bearer <access_token>` on every call. The token lasts 15 minutes; use `/auth/refresh`.

CORS: the backend only accepts calls from addresses listed in its `CORS_ORIGINS` setting. Tell the backend group
the address your development server uses (for example http://localhost:5173).
