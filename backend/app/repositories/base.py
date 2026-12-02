"""The base class for every repository.

Rules for every repository
  * Only database work lives here. No business decisions (those go in services).
  * Use the entity models (select, session.add). If you must write SQL, use text() with :named
    parameters. Never build SQL by joining user text into the string.
  * Never commit or roll back. get_session() does that once for the whole request.
"""
from sqlalchemy.orm import Session


class Repository:
    def __init__(self, session: Session):
        self.session = session
