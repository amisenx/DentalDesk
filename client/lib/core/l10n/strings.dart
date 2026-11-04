/// All user-facing strings of the client, in Farsi.
abstract final class S {
  // App
  static const appName = 'دنتال‌دسک';
  static const appTagline = 'مدیریت مطب دندان‌پزشکی';

  // Navigation
  static const navDashboard = 'داشبورد';
  static const navPatients = 'بیماران';
  static const navSessions = 'جلسات';
  static const navReports = 'گزارش‌ها';
  static const navSettings = 'تنظیمات';

  // Generic
  static const save = 'ذخیره';
  static const cancel = 'انصراف';
  static const edit = 'ویرایش';
  static const delete = 'حذف';
  static const add = 'افزودن';
  static const close = 'بستن';
  static const search = 'جستجو';
  static const loading = 'در حال بارگذاری…';
  static const retry = 'تلاش دوباره';
  static const confirm = 'تأیید';
  static const yes = 'بله';
  static const no = 'خیر';
  static const back = 'بازگشت';
  static const actions = 'عملیات';
  static const none = '—';
  static const required = 'الزامی';
  static const invalidNumber = 'عدد نامعتبر';
  static const saveReport = 'ذخیره گزارش';
  static const pdfSavedAndOpened = 'گزارش ساخته و باز شد';

  // Errors
  static const connectionError = 'اتصال به سرور برقرار نشد. سرور در حال اجراست؟';
  static const serverError = 'خطای سرور. لطفاً دوباره تلاش کنید.';
  static const unknownError = 'خطای نامشخص';
  static const deleteConfirm = 'آیا از حذف مطمئن هستید؟';

  // Dashboard
  static const dashboardTitle = 'داشبورد';
  static const today = 'امروز';
  static const totalPatients = 'کل بیماران';
  static const newThisMonth = 'بیماران جدید این ماه';
  static const totalDebt = 'کل بدهی';
  static const monthIncome = 'درآمد این ماه';
  static const newPatientsChart = 'ثبت بیمار در ۱۲ ماه اخیر';
  static const incomeChart = 'درآمد ۱۲ ماه اخیر';
  static const patientsUnit = 'بیمار';
  static const emptyChart = 'در این بازه داده‌ای ثبت نشده است.';
  static const todaySessions = 'جلسات امروز';
  static const todaySessionsHint = 'برای مشاهده پرونده، روی جلسه کلیک کنید';
  static const noSessionsToday = 'امروز جلسه‌ای زمان‌بندی نشده است.';
  static const quickActions = 'میان‌برها';
  static const quickRegister = 'ثبت بیمار جدید';
  static const quickReports = 'گزارش‌ها';

  // Patients
  static const patientsTitle = 'بیماران';
  static const searchPatients =
      'جستجو بر اساس نام، موبایل، کد ملی یا شماره پرونده…';
  static const registerPatient = 'ثبت بیمار';
  static const newPatient = 'بیمار جدید';
  static const noPatients = 'هنوز بیماری ثبت نشده است.';
  static const patientInfo = 'اطلاعات بیمار';
  static const medicalHistory = 'سوابق پزشکی';
  static const dentalHistory = 'سوابق دندانی';
  static const firstName = 'نام';
  static const lastName = 'نام خانوادگی';
  static const patientName = 'نام بیمار';
  static const mobile = 'موبایل';
  static const emergencyContact = 'تماس اضطراری';
  static const nationalCode = 'کد ملی';
  static const birthDate = 'تاریخ تولد';
  static const gender = 'جنسیت';
  static const male = 'آقا';
  static const female = 'خانم';
  static const married = 'متأهل';
  static const single = 'مجرد';
  static const occupation = 'شغل';
  static const address = 'نشانی';
  static const description = 'توضیحات';
  static const recordNumber = 'شماره پرونده';
  static const customRecordNumber = 'شماره پرونده دلخواه وارد می‌کنم';
  static const customRecordNumberHint =
      'در صورت فعال‌سازی، شماره پرونده به‌صورت دستی وارد می‌شود.';
  static const recordFinancials = 'خلاصه مالی پرونده';
  static const totalCost = 'هزینه کل';
  static const totalPaid = 'پرداخت‌شده';
  static const totalDebtOf = 'مانده بدهی';
  static const noDebt = 'بدون بدهی';
  static const drugAllergy = 'حساسیت دارویی';
  static const foodAllergy = 'حساسیت غذایی';
  static const allergyDescription = 'شرح حساسیت';
  static const heartDisease = 'بیماری قلبی';
  static const highBloodPressure = 'فشار خون';
  static const diabetes = 'دیابت';
  static const hepatitis = 'هپاتیت';
  static const hiv = 'اچ‌آی‌وی';
  static const thyroidDisease = 'بیماری تیروئید';
  static const bleedingDisorder = 'اختلال انعقادی';
  static const kidneyDisease = 'بیماری کلیوی';
  static const pregnancy = 'بارداری';
  static const smoker = 'سیگاری';
  static const previousSurgery = 'سابقه جراحی';
  static const specialDisease = 'بیماری خاص';
  static const currentMedication = 'داروهای مصرفی';
  static const chiefComplaint = 'شکایت اصلی';
  static const medicalNotes = 'یادداشت پزشکی';
  static const orthodontic = 'ارتودنسی';
  static const implant = 'ایمپلنت';
  static const prosthesis = 'پروتز';
  static const scaling = 'جرم‌گیری';
  static const rootCanal = 'عصب‌کشی';
  static const gumSurgery = 'جراحی لثه';
  static const jawJointProblem = 'مشکل مفصل فک';
  static const teethGrinding = 'دندان‌قروچه';
  static const otherDentalHistory = 'سایر سوابق دندانی';
  static const editPatient = 'ویرایش بیمار';
  static const deletePatient = 'حذف بیمار';
  static const deletePatientWarning = 'با حذف بیمار، پرونده او از دسترس خارج می‌شود. ادامه می‌دهید؟';
  static const patientSaved = 'بیمار ذخیره شد';
  static const patientDeleted = 'بیمار حذف شد';
  static const personalInfo = 'اطلاعات هویتی';
  static const medicalSection = 'بخش پزشکی';
  static const dentalSection = 'بخش دندانی';

  // Sessions
  static const sessionsTitle = 'جلسات درمان';
  static const addSession = 'رزرو جلسه جدید';
  static const newReservation = 'رزرو جلسه جدید';
  static const visitAndTreatment = 'ویزیت و درمان';
  static const reservationHint =
      'فقط تاریخ و ساعت نوبت را وارد کنید؛ هزینه و جزئیات درمان هنگام مراجعه بیمار ثبت می‌شود.';
  static const reserve = 'رزرو';
  static const select = 'انتخاب';
  static const sessionNumber = 'جلسه';
  static const treatmentDate = 'تاریخ درمان';
  static const sessionDate = 'تاریخ جلسه';
  static const sessionTime = 'ساعت جلسه';
  static const sessionStatus = 'وضعیت جلسه';
  static const changeSessionStatus = 'تغییر وضعیت جلسه';
  static const sessionStatusUpdated = 'وضعیت جلسه به‌روزرسانی شد';
  static const time = 'ساعت';
  static const otherTime = 'ساعت دیگر…';
  static const chiefComplaintField = 'شکایت';
  static const chiefComplaintHint = 'در صورت وجود';
  static const treatment = 'درمان انجام‌شده';
  static const treatmentDescription = 'شرح درمان';
  static const treatmentDescriptionHint = 'درمانی که روی بیمار انجام شد';
  static const doctorNotes = 'یادداشت پزشک';
  static const notesHint = 'نکات پیگیری، داروها، توصیه‌ها…';
  static const sessionCost = 'هزینه جلسه';
  static const paidAmount = 'پرداخت‌شده';
  static const remainingAmount = 'مانده';
  static const noSessions = 'هنوز جلسه‌ای ثبت نشده است.';
  static const sessionSaved = 'جلسه ذخیره شد';
  static const sessionDeleted = 'جلسه حذف شد';
  static const editSession = 'ویرایش جلسه';
  static const deleteSession = 'حذف جلسه';
  static const deleteSessionWarning = 'این جلسه و دندان‌های درمان‌شده آن حذف می‌شود.';

  // Session management (search page)
  static const sessionsManagement = 'مدیریت جلسات';
  static const sessionsManagementHint =
      'جستجو، رزرو و ثبت ویزیت جلسات درمانی بیماران';
  static const fromDate = 'از تاریخ';
  static const toDate = 'تا تاریخ';
  static const allStatuses = 'همه وضعیت‌ها';
  static const noSessionsFound = 'جلسه‌ای با این شرایط پیدا نشد.';
  static const selectPatient = 'انتخاب بیمار';
  static const searchPatientHint = 'نام، شماره پرونده یا موبایل…';

  // Treated teeth
  static const teethAndImages = 'دندان‌ها و تصاویر';
  static const addTooth = 'افزودن دندان';
  static const selectToothPrompt =
      'از روی نقشه دهان، دندان موردنظر را انتخاب کنید';
  static const selectToothFirst = 'ابتدا یک دندان از نقشه دهان انتخاب کنید';
  static const selectedTooth = 'دندان انتخاب‌شده';
  static const markedInChart = 'در نقشه دهان مشخص است';
  static const toothAlreadyInSession =
      'این دندان قبلاً در همین جلسه ثبت شده است';
  static const quadrant = 'ربع';
  static const toothNumber = 'شماره دندان';
  static const toothDescription = 'شرح درمان دندان';
  static const toothNotes = 'یادداشت دندان';
  static const noTeeth = 'دندانی برای این جلسه ثبت نشده است.';
  static const toothSaved = 'دندان ثبت شد';
  static const toothUpdated = 'دندان به‌روزرسانی شد';
  static const toothDeleted = 'دندان حذف شد';
  static const deleteToothWarning =
      'حذف دندان، تصاویر قبل و بعد آن را هم حذف می‌کند. ادامه می‌دهید؟';
  static const toothHistory = 'سابقه درمان این دندان';
  static const noToothHistory = 'سابقه‌ای برای این دندان ثبت نشده است.';
  static const teethCount = 'دندان';

  // Tooth images
  static const toothImages = 'تصاویر دندان';
  static const beforeTreatment = 'قبل از درمان';
  static const afterTreatment = 'بعد از درمان';
  static const viewImage = 'مشاهده تصویر';
  static const uploadBeforeImage = 'افزودن تصویر قبل';
  static const uploadAfterImage = 'افزودن تصویر بعد';
  static const selectImage = 'انتخاب تصویر';
  static const imageUploaded = 'تصویر بارگذاری شد';
  static const imageDeleted = 'تصویر حذف شد';
  static const noImages = 'تصویری ثبت نشده است.';
  static const invalidImage =
      'تنها تصاویر واقعی JPEG یا PNG با حجم حداکثر ۸ مگابایت مجاز است.';

  // Attachments
  static const attachmentsTitle = 'فایل‌ها';
  static const fileTitle = 'عنوان فایل';
  static const fileName = 'نام فایل';
  static const fileSize = 'حجم';
  static const download = 'دانلود';

  // Reports
  static const reportsTitle = 'گزارش‌ها';
  static const grandTotal = 'جمع کل';
  static const patientRecordReport = 'گزارش پرونده پزشکی';
  static const patientRecordReportDesc =
      'مشخصات بیمار، سوابق پزشکی و دندانی، همه جلسات درمان و خلاصه مالی';
  static const sessionReport = 'گزارش جلسه درمان';
  static const sessionReportDesc =
      'اطلاعات جلسه، دندان‌های درمان‌شده، تصاویر قبل و بعد و اطلاعات مالی';
  static const selectSession = 'انتخاب جلسه';
  static const downloadReport = 'دانلود گزارش';
  static const reportSavedTo = 'گزارش در مسیر زیر ذخیره شد';

  // Settings
  static const settingsTitle = 'تنظیمات';
  static const connection = 'اتصال به سرور';
  static const serverAddress = 'نشانی سرور';
  static const testConnection = 'بررسی اتصال';
  static const connected = 'متصل';
  static const notConnected = 'قطع';
  static const clinicInfo = 'اطلاعات مطب';
  static const clinicName = 'نام مطب';
  static const dentistName = 'نام دندان‌پزشک';
  static const specialty = 'تخصص';
  static const medicalCouncil = 'شماره نظام پزشکی';
  static const phone = 'تلفن';
  static const clinicAddress = 'نشانی مطب';
  static const settingsSaved = 'تنظیمات ذخیره شد';
  static const about = 'درباره برنامه';

  // -------------------------------------------------- search & filtering
  static const searchAllFields = 'همه موارد';
  static const searchByName = 'نام';
  static const searchByMobile = 'موبایل';
  static const searchByNationalCode = 'کد ملی';
  static const searchByRecordNumber = 'شماره پرونده';
  static const debtorsOnly = 'فقط بدهکاران';
  static const noDebtorsFilter = 'هیچ بیمار بدهکاری وجود ندارد.';
  static const noSearchResult = 'موردی یافت نشد.';
  static const sortBy = 'مرتب‌سازی';
  static const sortNewestFirst = 'جدیدترین';
  static const sortOldestFirst = 'قدیمی‌ترین';

  // ------------------------------------------------------ finance section
  static const navFinance = 'مالی';
  static const financeTitle = 'مدیریت مالی';
  static const financeSubtitle = 'نمای کلی درآمد، بدهی و وضعیت مالی مطب';
  static const debtorsTitle = 'بدهکاران';
  static const noDebtors = 'بدهکاری ثبت نشده است.';
  static const monthIncomeChart = 'درآمد ۱۲ ماه اخیر';

  // ---------------------------------------------------- session date rule
  static const sessionDatePast =
      'تاریخ و ساعت جلسه باید در آینده باشد؛ تاریخ یا ساعت گذشته یا حاضر قابل رزرو نیست.';

  // ------------------------------------------------------ image download
  static const saveImage = 'ذخیره تصویر';
  static const imageSavedTo = 'تصویر در مسیر زیر ذخیره شد';
  static const downloadImage = 'دانلود تصویر';
}
