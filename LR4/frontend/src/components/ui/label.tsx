import * as React from "react";

import { cn } from "@/lib/utils";

const Label = React.forwardRef<HTMLLabelElement, React.LabelHTMLAttributes<HTMLLabelElement>>(
  ({ className, ...props }, ref) => (
    <label ref={ref} className={cn("mb-1.5 flex items-center gap-2 text-sm font-medium leading-none", className)} {...props} />
  ),
);
Label.displayName = "Label";

export { Label };
