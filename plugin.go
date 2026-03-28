package eloquent

import (
	"embed"
	"fmt"
	"io/fs"

	"github.com/stephenafamo/bob/gen"
)

//go:embed templates
var templates embed.FS

// Name returns the name of the plugin
func (p EloquentPlugin) Name() string {
	return "eloquent"
}

func Eloquent() gen.StatePlugin[any] {
	return EloquentPlugin{}
}

type EloquentPlugin struct {
	disabled *bool
}

// PlugState modifies the generation state to add eloquent templates to the models output
func (p EloquentPlugin) PlugState(state *gen.State[any]) error {
	// Get the templates subdirectory
	templatesFS, err := fs.Sub(templates, "templates")
	if err != nil {
		return fmt.Errorf("failed to get templates subdirectory: %w", err)
	}
	for _, output := range state.Outputs {
		if output.Key == "models" {
			output.Templates = append(output.Templates, templatesFS)
			break
		}
	}

	return nil
}
