package core

import (
	"bytes"
	"net/http"
	"testing"
	"time"
)

func TestHandleSpeedTestCompletesDownload(t *testing.T) {
	withProbeProxies(t, "node-a")
	payload := bytes.Repeat([]byte("a"), 256*1024)
	server := probeServer(t, func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write(payload)
	})

	result := handleSpeedTest(&SpeedTestParams{
		ProxyName: "node-a",
		Url:       server.URL,
		Timeout:   5000,
	})

	if result.Error != "" {
		t.Fatalf("error = %q, want none", result.Error)
	}
	if result.Incomplete {
		t.Errorf("incomplete = true, want false")
	}
	if result.Bytes != int64(len(payload)) {
		t.Errorf("bytes = %d, want %d", result.Bytes, len(payload))
	}
	if result.DurationMs <= 0 {
		t.Errorf("durationMs = %d, want > 0", result.DurationMs)
	}
	if result.Mbps <= 0 {
		t.Errorf("mbps = %f, want > 0", result.Mbps)
	}
}

func TestHandleSpeedTestReportsIncompleteOnTimeoutWithPartialBytes(t *testing.T) {
	withProbeProxies(t, "node-a")
	chunk := bytes.Repeat([]byte("b"), 64*1024)
	server := probeServer(t, func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Length", "10000000")
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write(chunk)
		if flusher, ok := w.(http.Flusher); ok {
			flusher.Flush()
		}
		select {
		case <-r.Context().Done():
		case <-time.After(3 * time.Second):
		}
	})

	result := handleSpeedTest(&SpeedTestParams{
		ProxyName: "node-a",
		Url:       server.URL,
		Timeout:   250,
	})

	if !result.Incomplete {
		t.Errorf("incomplete = false, want true")
	}
	if result.Bytes < int64(len(chunk)) {
		t.Errorf("bytes = %d, want at least %d", result.Bytes, len(chunk))
	}
	if result.Mbps <= 0 {
		t.Errorf("mbps = %f, want > 0 for partial download", result.Mbps)
	}
	if result.Error != probeErrorTimeout {
		t.Errorf("error = %q, want %q", result.Error, probeErrorTimeout)
	}
}

func TestHandleSpeedTestRejectsUnknownProxyOrEmptyUrl(t *testing.T) {
	withProbeProxies(t, "node-a")
	if res := handleSpeedTest(&SpeedTestParams{ProxyName: "missing", Url: "http://127.0.0.1"}); res.Error != probeErrorFailed {
		t.Errorf("unknown proxy error = %q, want %q", res.Error, probeErrorFailed)
	}
	if res := handleSpeedTest(&SpeedTestParams{ProxyName: "node-a"}); res.Error != probeErrorFailed {
		t.Errorf("empty url error = %q, want %q", res.Error, probeErrorFailed)
	}
}

func TestHandleSpeedTestFailsOnNonSuccessStatus(t *testing.T) {
	withProbeProxies(t, "node-a")
	server := probeServer(t, func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(http.StatusServiceUnavailable)
	})

	result := handleSpeedTest(&SpeedTestParams{
		ProxyName: "node-a",
		Url:       server.URL,
		Timeout:   3000,
	})

	if result.Error == "" {
		t.Errorf("error = empty, want non-empty for HTTP 503")
	}
	if result.Bytes != 0 {
		t.Errorf("bytes = %d, want 0", result.Bytes)
	}
}

func TestHandleSpeedTestReportsEmptyDownload(t *testing.T) {
	withProbeProxies(t, "node-a")
	server := probeServer(t, func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(http.StatusOK)
	})

	result := handleSpeedTest(&SpeedTestParams{
		ProxyName: "node-a",
		Url:       server.URL,
		Timeout:   5000,
	})

	if !result.Incomplete || result.Bytes != 0 || result.Error != probeErrorFailed {
		t.Errorf("result = %+v, want incomplete empty download", result)
	}
}
