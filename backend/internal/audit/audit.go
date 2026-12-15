// Package audit records who changed what (CFG-12, NFR-9).
package audit

import (
	"context"
	"encoding/json"
	"net/http"
	"time"

	"bappaapp.com/backend/internal/platform/database"
	"bappaapp.com/backend/internal/platform/httpx"
)

// Log writes an audit entry. Pass the transaction that made the change so
// both commit together. An empty actor means a system change.
func Log(ctx context.Context, db database.DBTX, actor, action, entity, entityID string, detail any) error {
	var actorArg any
	if actor != "" {
		actorArg = actor
	}
	b, err := json.Marshal(detail)
	if err != nil {
		return err
	}
	_, err = db.Exec(ctx,
		`INSERT INTO audit_log (actor, action, entity, entity_id, detail) VALUES ($1::uuid, $2, $3, $4, $5)`,
		actorArg, action, entity, entityID, b)
	return err
}

type Entry struct {
	ID       int64           `json:"id"`
	Actor    string          `json:"actor"`
	Action   string          `json:"action"`
	Entity   string          `json:"entity"`
	EntityID string          `json:"entity_id"`
	Detail   json.RawMessage `json:"detail"`
	At       time.Time       `json:"at"`
}

// ListHandler serves the latest audit entries to admins.
func ListHandler(db database.DBTX) httpx.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) error {
		limit := httpx.QueryInt(r, "limit", 100, 1, 500)
		rows, err := db.Query(r.Context(), `SELECT id, coalesce(actor::text, ''), action, entity, entity_id,
			coalesce(detail, 'null'::jsonb), at FROM audit_log ORDER BY at DESC, id DESC LIMIT $1`, limit)
		if err != nil {
			return err
		}
		defer rows.Close()
		entries := []Entry{}
		for rows.Next() {
			var e Entry
			var detail []byte
			if err := rows.Scan(&e.ID, &e.Actor, &e.Action, &e.Entity, &e.EntityID, &detail, &e.At); err != nil {
				return err
			}
			e.Detail = detail
			entries = append(entries, e)
		}
		if err := rows.Err(); err != nil {
			return err
		}
		return httpx.WriteJSON(w, http.StatusOK, map[string]any{"entries": entries})
	}
}
