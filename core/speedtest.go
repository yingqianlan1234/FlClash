package core

import (
	"context"
	"errors"
	"fmt"
	"io"
	"strconv"
	"time"

	"github.com/metacubex/http"
	"github.com/metacubex/mihomo/component/ca"
)

const (
	defaultSpeedTestTimeout = 30 * time.Second
	speedTestReadChunk      = 32 * 1024
	speedTestMaxBytes       = 100 * 1024 * 1024
)

type SpeedTestParams struct {
	ProxyName string `json:"proxy-name"`
	Url       string `json:"url"`
	Timeout   int64  `json:"timeout"`
}

type SpeedTestResult struct {
	Bytes      int64   `json:"bytes"`
	DurationMs int64   `json:"duration-ms"`
	Mbps       float64 `json:"mbps"`
	Incomplete bool    `json:"incomplete,omitempty"`
	Error      string  `json:"error,omitempty"`
}

func handleSpeedTest(params *SpeedTestParams) *SpeedTestResult {
	if params == nil || params.Url == "" {
		return &SpeedTestResult{Error: probeErrorFailed}
	}

	dialer := &probeDialer{}
	if params.ProxyName != "" {
		dialer.proxy = lookupProxy(params.ProxyName)
		if dialer.proxy == nil {
			return &SpeedTestResult{Error: probeErrorFailed}
		}
	}

	tlsConfig, err := ca.GetTLSConfig(ca.Option{})
	if err != nil {
		return &SpeedTestResult{Error: probeErrorFailed}
	}

	timeout := timeoutFromMillis(params.Timeout, defaultSpeedTestTimeout)
	ctx, cancel := context.WithTimeout(context.Background(), timeout)
	defer cancel()

	request, err := http.NewRequestWithContext(ctx, http.MethodGet, params.Url, nil)
	if err != nil {
		return &SpeedTestResult{Error: probeErrorFailed}
	}
	request.Header.Set("User-Agent", browserUserAgent)
	request.Header.Set("Accept-Encoding", "identity")
	expectedBytes := responseSizeRequested(request)

	transport := &http.Transport{
		DialContext:         dialer.dial,
		TLSClientConfig:     tlsConfig,
		TLSHandshakeTimeout: timeout,
		MaxIdleConns:        1,
		IdleConnTimeout:     timeout,
	}
	defer transport.CloseIdleConnections()
	client := &http.Client{Transport: transport}

	start := time.Now()
	response, err := client.Do(request)
	if err != nil {
		return &SpeedTestResult{
			DurationMs: time.Since(start).Milliseconds(),
			Incomplete: true,
			Error:      probeErrorKind(err),
		}
	}
	defer func() {
		_ = response.Body.Close()
	}()

	if response.StatusCode < http.StatusOK || response.StatusCode >= http.StatusMultipleChoices {
		return &SpeedTestResult{Error: fmt.Sprintf("http_%d", response.StatusCode)}
	}

	var totalBytes int64
	buf := make([]byte, speedTestReadChunk)
	var readErr error
	for totalBytes < speedTestMaxBytes {
		remaining := speedTestMaxBytes - totalBytes
		slice := buf
		if remaining < int64(len(slice)) {
			slice = buf[:remaining]
		}
		n, err := response.Body.Read(slice)
		if n > 0 {
			totalBytes += int64(n)
		}
		if err != nil {
			if !errors.Is(err, io.EOF) {
				readErr = err
			}
			break
		}
	}

	durationMs := time.Since(start).Milliseconds()
	if totalBytes > 0 && durationMs <= 0 {
		durationMs = 1
	}

	incomplete := readErr != nil || totalBytes == 0 ||
		totalBytes < max(expectedBytes, response.ContentLength) ||
		(totalBytes == speedTestMaxBytes && response.ContentLength < 0)

	var mbps float64
	if totalBytes > 0 && durationMs > 0 {
		mbps = float64(totalBytes) * 8.0 / (float64(durationMs) * 1000.0)
	}
	result := &SpeedTestResult{
		Bytes:      totalBytes,
		DurationMs: durationMs,
		Mbps:       mbps,
		Incomplete: incomplete,
	}
	if readErr != nil {
		result.Error = probeErrorKind(readErr)
	} else if totalBytes == 0 {
		result.Error = probeErrorFailed
	}
	return result
}

func responseSizeRequested(request *http.Request) int64 {
	if request.URL.Hostname() != "speed.cloudflare.com" || request.URL.Path != "/__down" {
		return 0
	}
	size, _ := strconv.ParseInt(request.URL.Query().Get("bytes"), 10, 64)
	return size
}
