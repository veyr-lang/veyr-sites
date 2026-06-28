import { defineConfig } from "astro/config";
import starlight from "@astrojs/starlight";

export default defineConfig({
  site: "https://docs.veyr.dev",
  output: "static",
  trailingSlash: "never",
  integrations: [
    starlight({
      title: "Veyr",
      description: "Documentation for the Veyr programming language.",
      customCss: ["./src/styles/custom.css"],
      disable404Route: true,
      social: [
        {
          icon: "codeberg",
          label: "Codeberg",
          href: "https://codeberg.org/veyr-lang/veyr",
        },
      ],
      sidebar: [
        {
          label: "Start Here",
          items: [{ label: "Overview", link: "/" }, "getting-started"],
        },
        {
          label: "Language",
          items: [{ autogenerate: { directory: "language" } }],
        },
        {
          label: "Reference",
          items: [{ autogenerate: { directory: "reference" } }],
        },
        {
          label: "Internals",
          items: [{ autogenerate: { directory: "internals" } }],
        },
        {
          label: "Contribute",
          items: [{ autogenerate: { directory: "contribute" } }],
        },
      ],
    }),
  ],
});
