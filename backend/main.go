package main

import (
	"context"
	"encoding/json"
	"fmt"
	"log"
	"net/http"
	"os"
	"time"

	"github.com/jackc/pgx/v5"
)

func main() {
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	// Register handlers
	http.HandleFunc("/", helloHandler)
	http.HandleFunc("/db", dbHandler) // ← new DB endpoint

	log.Printf("Starting backend server on :%s", port)
	log.Fatal(http.ListenAndServe(":"+port, nil))
}

// Static hello endpoint (unchanged)
func helloHandler(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")

	response := map[string]string{
		"message":   "Hello from Go backend server",
		"hostname":  os.Getenv("HOSTNAME"),
		"timestamp": time.Now().Format(time.RFC3339),
		"status":    "healthy",
	}

	json.NewEncoder(w).Encode(response)
}

// New endpoint: connects to PostgreSQL and returns server version
func dbHandler(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")

	// Read connection string from environment (recommended format)
	connString := os.Getenv("DATABASE_URL")
	if connString == "" {
		http.Error(w, `{"error": "DATABASE_URL environment variable not set"}`, http.StatusInternalServerError)
		return
	}

	// Connect (pgx uses connection pooling internally)
	ctx := context.Background()
	conn, err := pgx.Connect(ctx, connString)
	if err != nil {
		http.Error(w, fmt.Sprintf(`{"error": "Failed to connect to database: %v"}`, err), http.StatusInternalServerError)
		return
	}
	defer conn.Close(ctx)

	// Simple test query: get PostgreSQL server version
	var version string
	err = conn.QueryRow(ctx, "SELECT version()").Scan(&version)
	if err != nil {
		http.Error(w, fmt.Sprintf(`{"error": "Query failed: %v"}`, err), http.StatusInternalServerError)
		return
	}

	// Success response
	response := map[string]string{
		"status":  "connected",
		"db_version": version,
		"timestamp": time.Now().Format(time.RFC3339),
	}

	json.NewEncoder(w).Encode(response)
}