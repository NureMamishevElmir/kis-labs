import { NavLink, Outlet } from "react-router-dom";
import { BarChart3, Clapperboard, Film, ShoppingCart, Tag } from "lucide-react";

import { cn } from "@/lib/utils";

const NAV_ITEMS = [
  { to: "/", label: "Каталог", icon: Film, end: true },
  { to: "/rental", label: "Оренда фільму", icon: ShoppingCart },
  { to: "/analytics", label: "Аналітика", icon: BarChart3 },
  { to: "/price", label: "Зміна ціни", icon: Tag },
];

const Layout = () => (
  <div className="flex min-h-screen flex-col md:flex-row">
    <aside className="bg-sidebar text-sidebar-foreground md:sticky md:top-0 md:h-screen md:w-60 md:shrink-0">
      <div className="flex items-center gap-2 border-b border-sidebar-border px-5 py-4">
        <Clapperboard className="h-6 w-6 text-primary" />
        <div>
          <div className="font-semibold text-white">Онлайн-кінотеатр</div>
          <div className="text-xs opacity-60">ЛР4 · PostgreSQL cinema</div>
        </div>
      </div>
      <nav className="flex gap-1 overflow-x-auto p-3 md:flex-col">
        {NAV_ITEMS.map(({ to, label, icon: Icon, end }) => (
          <NavLink
            key={to}
            to={to}
            end={end}
            className={({ isActive }) =>
              cn(
                "flex items-center gap-3 whitespace-nowrap rounded-md px-3 py-2 text-sm transition-colors hover:bg-sidebar-accent",
                isActive && "bg-primary text-primary-foreground hover:bg-primary",
              )
            }
          >
            <Icon className="h-4 w-4" />
            {label}
          </NavLink>
        ))}
      </nav>
      <div className="hidden px-5 pb-4 text-xs opacity-50 md:absolute md:bottom-0 md:block">
        Корпоративні інформаційні системи
      </div>
    </aside>

    <main className="flex-1 px-4 py-6 md:px-8">
      <div className="mx-auto max-w-7xl">
        <Outlet />
      </div>
    </main>
  </div>
);

export default Layout;
