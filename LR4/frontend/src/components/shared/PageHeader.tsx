import type { ReactNode } from "react";

import { Badge } from "@/components/ui/badge";

interface PageHeaderProps {
  title: string;
  description: string;
  /** Вимога лабораторної роботи, яку демонструє сторінка. */
  requirement: string;
  children?: ReactNode;
}

const PageHeader = ({ title, description, requirement, children }: PageHeaderProps) => (
  <div className="mb-6">
    <Badge variant="secondary" className="mb-2">
      {requirement}
    </Badge>
    <h1 className="text-2xl font-bold tracking-tight">{title}</h1>
    <p className="mt-1 max-w-3xl text-muted-foreground">{description}</p>
    {children}
  </div>
);

export default PageHeader;
