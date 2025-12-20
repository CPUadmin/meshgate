import { createContext } from "react";

export type UiState = {
  activeRoomId: string;
  setActiveRoomId: (id: string) => void;
};

export const UiContext = createContext<UiState>({
  activeRoomId: "wg-0",
  setActiveRoomId: () => {},
});