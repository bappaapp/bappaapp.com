package i18n

import (
	"fmt"
	"time"
)

func versionOf(latest time.Time, count int) string {
	return fmt.Sprintf("%d-%d", latest.UnixMicro(), count)
}
