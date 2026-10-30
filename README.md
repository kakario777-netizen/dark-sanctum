# 엠버폴 (dark-sanctum)

디아블로2 시스템을 옮긴 1인용 모바일 액션 RPG. 게임 본체는 `game/index.html` 한 파일이고,
`main`에 올리면 GitHub Actions가 안드로이드 APK로 빌드해 Releases에 올립니다.

- 최신 APK: 저장소의 **Releases → 가장 최근 빌드 → Assets**
- 같은 서명 키(`app/emberfall.keystore`)로 빌드하므로 지우지 않고 덮어서 설치됩니다.
