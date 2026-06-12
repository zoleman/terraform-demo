# Build stage
FROM golang:alpine AS builder
WORKDIR /app

# Copy go.mod and go.sum first → better layer caching
COPY go.mod go.sum ./

# Download dependencies (only changes when go.mod/go.sum change)
RUN go mod download

# Copy source code
COPY main.go .

# Build the binary
RUN go build -o server main.go

# Final stage – very small
FROM golang:alpine
WORKDIR /app
COPY --from=builder /app/server .
EXPOSE 8080
CMD ["./server"]