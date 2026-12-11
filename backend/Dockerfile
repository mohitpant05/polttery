# Build from the repo root: docker build -f backend/Dockerfile -t farmops-api .
FROM golang:1.24-alpine AS builder

ENV CGO_ENABLED=0
RUN apk add --no-cache git ca-certificates

RUN go install github.com/bufbuild/buf/cmd/buf@v1.50.0 \
 && go install google.golang.org/protobuf/cmd/protoc-gen-go@v1.36.5 \
 && go install connectrpc.com/connect/cmd/protoc-gen-connect-go@v1.18.1

WORKDIR /src
COPY backend/go.mod backend/go.sum backend/
RUN cd backend && go mod download

COPY buf.yaml buf.gen.go.yaml ./
COPY proto ./proto
COPY backend ./backend
RUN buf generate --template buf.gen.go.yaml \
 && cd backend && go build -trimpath -ldflags="-s -w" -o /out/api ./cmd/api

FROM gcr.io/distroless/static-debian12:nonroot
COPY --from=builder /out/api /api
EXPOSE 8080
ENTRYPOINT ["/api"]
