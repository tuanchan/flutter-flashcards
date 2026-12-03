part of flutterflashcard_main;

extension CreateCoursePageStatePart02 on _CreateCoursePageState {
  void openSettingPopup() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, modalSetState) {
            void refresh() {
              modalSetState(() {});
              setState(() {});
            }

            return AppSurface(
              margin: EdgeInsets.all(14),
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.panel,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.border, width: 1.4),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.border,
                    offset: Offset(0, 7),
                    blurRadius: 0,
                  ),
                  BoxShadow(
                    color: Color(0x22000000),
                    offset: Offset(0, 20),
                    blurRadius: 26,
                  ),
                ],
              ),
              child: SafeArea(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          AppIcon(
                            Icons.settings,
                            color: AppColors.border,
                            size: 26,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: AppText(
                              "Tùy chỉnh học phần",
                              style: TextStyle(
                                color: AppColors.text,
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          StudipheIconButton(
                            liquidGlass: AppAppearance.liquidGlass,
                            onPressed: () => Navigator.pop(context),
                            icon: AppIcon(
                              Icons.close,
                              color: AppColors.onIconButton,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 16),
                      CompactSelectBox(
                        title: "GIỮA THUẬT NGỮ VÀ ĐỊNH NGHĨA",
                        value: termSeparatorType,
                        items: [
                          CompactSelectItem(value: "tab", label: "Tab"),
                          CompactSelectItem(
                            value: "underscore",
                            label: "Gạch dưới _",
                          ),
                          CompactSelectItem(
                            value: "custom",
                            label: "Tùy chỉnh",
                          ),
                        ],
                        onChanged: (value) {
                          termSeparatorType = value == "comma"
                              ? "underscore"
                              : value;
                          this.saveCreateCourseSettings();
                          refresh();
                        },
                        customController: customTermSepController,
                        customHint: "vd: |",
                        showCustomInput: termSeparatorType == "custom",
                        onCustomChanged: (_) {
                          this.saveCreateCourseSettings();
                          refresh();
                        },
                      ),
                      SizedBox(height: 14),
                      CompactSelectBox(
                        title: "GIỮA CÁC THẺ",
                        value: cardSeparatorType,
                        items: [
                          CompactSelectItem(
                            value: "newline",
                            label: "Dòng mới",
                          ),
                          CompactSelectItem(
                            value: "semicolon",
                            label: "Chấm phẩy ;",
                          ),
                          CompactSelectItem(
                            value: "custom",
                            label: "Tùy chỉnh",
                          ),
                        ],
                        onChanged: (value) {
                          cardSeparatorType = value;
                          this.saveCreateCourseSettings();
                          refresh();
                        },
                        customController: customCardSepController,
                        customHint: "vd: ###",
                        showCustomInput: cardSeparatorType == "custom",
                        onCustomChanged: (_) {
                          this.saveCreateCourseSettings();
                          refresh();
                        },
                      ),
                      SizedBox(height: 14),
                      this.buildTopicSetting(modalSetState),
                      SizedBox(height: 14),
                      this.buildLanguageSetting(modalSetState),
                      SizedBox(height: 18),
                      BigPopupButton(
                        text: "Xong",
                        icon: Icons.check,
                        color: AppColors.green,
                        onTap: () {
                          this.saveCreateCourseSettings();
                          Navigator.pop(context);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget buildTopicSetting(StateSetter modalSetState) {
    return AppSurface(
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.panel2,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle("CHỦ ĐỀ HỌC PHẦN"),
          SizedBox(height: 10),
          if (availableTopics.isEmpty)
            AppText(
              "Chưa có chủ đề. Khi lưu sẽ tự tạo theo tên học phần.",
              style: TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            )
          else
            AppSurface(
              height: 48,
              padding: EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AppColors.inputFill,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: DropdownButtonHideUnderline(
                child: StudipheDropdownButton<int>(
                  liquidGlass: AppAppearance.liquidGlass,
                  value: selectedTopicId,
                  hint: AppText(
                    "Chọn chủ đề",
                    style: TextStyle(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  isExpanded: true,
                  dropdownColor: AppAppearance.menuFill,
                  iconEnabledColor: AppColors.onIconButton,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                  items: availableTopics
                      .map(
                        (topic) => AppDropdownMenuItem<int>(
                          value: topic.id,
                          child: AppText(topic.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    modalSetState(() {
                      selectedTopicId = value;
                    });
                    setState(() {});
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget buildLanguageSetting(StateSetter modalSetState) {
    return AppSurface(
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.panel2,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle("NGÔN NGỮ HỌC PHẦN"),
          SizedBox(height: 10),
          AppSurface(
            height: 48,
            padding: EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: DropdownButtonHideUnderline(
              child: StudipheDropdownButton<String>(
                liquidGlass: AppAppearance.liquidGlass,
                value: selectedLanguage,
                isExpanded: true,
                dropdownColor: AppAppearance.menuFill,
                iconEnabledColor: AppColors.onIconButton,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
                items: [
                  AppDropdownMenuItem(
                    value: "Tiếng Trung Phồn thể (Traditional Chinese)",
                    child: AppText("Tiếng Trung Phồn thể"),
                  ),
                  AppDropdownMenuItem(
                    value: "Tiếng Trung Giản thể (Simplified Chinese)",
                    child: AppText("Tiếng Trung Giản thể"),
                  ),
                  AppDropdownMenuItem(
                    value: "Tiếng Anh (English)",
                    child: AppText("Tiếng Anh"),
                  ),
                  AppDropdownMenuItem(
                    value: "Tiếng Đức (German)",
                    child: AppText("Tiếng Đức"),
                  ),
                  AppDropdownMenuItem(
                    value: "Tiếng Nhật (Japanese)",
                    child: AppText("Tiếng Nhật"),
                  ),
                  AppDropdownMenuItem(
                    value: "Tiếng Hàn (Korean)",
                    child: AppText("Tiếng Hàn"),
                  ),
                  AppDropdownMenuItem(
                    value: "Tiếng Việt (Vietnamese)",
                    child: AppText("Tiếng Việt"),
                  ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  modalSetState(() {
                    selectedLanguage = value;
                  });
                  this.saveCreateCourseSettings();
                  setState(() {});
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildTopBar() {
    return Padding(
      padding: EdgeInsets.fromLTRB(10, 10, 10, 8),
      child: Row(
        children: [
          SmallIcon3DButton(
            icon: Icons.arrow_back,
            color: AppColors.red,
            onTap: () => Navigator.pop(context),
          ),
          SizedBox(width: 8),
          Expanded(
            child: LightInput(
              controller: titleController,
              hintText: "Tên học phần...",
              height: 48,
            ),
          ),
          SizedBox(width: 8),
          SmallIcon3DButton(
            icon: Icons.settings,
            color: AppColors.blue,
            onTap: this.openSettingPopup,
          ),
          SizedBox(width: 8),
          SmallIcon3DButton(
            icon: Icons.visibility,
            color: AppColors.yellow,
            onTap: () => this.updatePreview(scrollToPreview: true),
          ),
          SizedBox(width: 8),
          SmallIcon3DButton(
            icon: Icons.save,
            color: AppColors.green,
            onTap: this.saveCourse,
          ),
        ],
      ),
    );
  }

  Widget buildDataInput() {
    return AppSurface(
      height: MediaQuery.of(context).size.height * 0.58,
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: AppColors.border,
            offset: Offset(0, 7),
            blurRadius: 0,
          ),
          BoxShadow(
            color: Color(0x18000000),
            offset: Offset(0, 18),
            blurRadius: 26,
          ),
        ],
      ),
      child: TextField(
        controller: dataController,
        maxLines: null,
        expands: true,
        textAlignVertical: TextAlignVertical.top,
        style: TextStyle(
          color: AppColors.text,
          fontSize: 15,
          height: 1.6,
          fontFamily: "monospace",
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          border: InputBorder.none,
          contentPadding: EdgeInsets.all(16),
          hintText:
              "Từ 1\tĐịnh nghĩa 1\nTừ 2\tĐịnh nghĩa 2\nTừ 3\tĐịnh nghĩa 3",
          hintStyle: TextStyle(color: AppColors.muted, fontFamily: "monospace"),
        ),
      ),
    );
  }

  Widget buildPreviewTitle() {
    return Row(
      children: [
        SectionTitle("XEM TRƯỚC"),
        SizedBox(width: 8),
        AppSurface(
          width: 26,
          height: 7,
          decoration: BoxDecoration(
            color: AppColors.border,
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ],
    );
  }

  Widget buildPreviewBox() {
    return AppSurface(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: 230),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Color(0xff0b0d12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Color(0xff242a36)),
      ),
      child: previewItems.isEmpty
          ? Center(
              child: AppText(
                "Chưa có dữ liệu xem trước",
                style: TextStyle(
                  color: Color(0xffa8b6d6),
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          : Column(
              children: List.generate(previewItems.length, (index) {
                final item = previewItems[index];

                return AppSurface(
                  margin: EdgeInsets.only(bottom: 10),
                  padding: EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Color(0xff080a0f),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Color(0xff242a36)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppSurface(
                        width: 32,
                        height: 32,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Color(0xff4268ff),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: AppText(
                          "${index + 1}",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              item.term,
                              style: TextStyle(
                                color: Color(0xfff8fbff),
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            SizedBox(height: 6),
                            AppText(
                              item.definition,
                              style: TextStyle(
                                color: Color(0xffa8b6d6),
                                fontSize: 14,
                                height: 1.4,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
    );
  }
}
