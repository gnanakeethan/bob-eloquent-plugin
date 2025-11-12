package eloquent

import (
	"embed"
	"fmt"
	"io/fs"

	"github.com/stephenafamo/bob/gen"
)

//go:embed templates
var templates embed.FS

// Plugin provides Laravel Eloquent-style helper methods for Bob ORM models
type Plugin struct{}

// Name returns the name of the plugin
func (p Plugin) Name() string {
	return "eloquent"
}

// PlugState modifies the generation state to add eloquent templates to the models output
func (p Plugin) PlugState(state *gen.State[any]) error {
	// Get the templates subdirectory
	templatesFS, err := fs.Sub(templates, "templates")
	if err != nil {
		return fmt.Errorf("failed to get templates subdirectory: %w", err)
	}

	// Find the models output and add our templates
	for i, output := range state.Outputs {
		if output.Key == "models" {
			// Add our eloquent templates to the models output
			state.Outputs[i].Templates = append(state.Outputs[i].Templates, templatesFS)
			break
		}
	}

	return nil
}

// New creates a new instance of the Eloquent plugin
func New() *Plugin {
	return &Plugin{}
}
