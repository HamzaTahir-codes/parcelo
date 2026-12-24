namespace Parcelo.Controls;

/// <summary>
/// A product photo with pinch and double-tap zoom (S18, a launch requirement). Drag moves a zoomed photo.
/// <see cref="ZoomChanged"/> lets the gallery stop swiping while a photo is zoomed in.
/// </summary>
public sealed class ZoomImage : ContentView
{
    public static readonly BindableProperty SourceProperty = BindableProperty.Create(
        nameof(Source), typeof(ImageSource), typeof(ZoomImage),
        propertyChanged: (view, _, value) => ((ZoomImage)view).OnSourceChanged(value as ImageSource));

    private const double MaxScale = 4;
    private const double DoubleTapScale = 2.5;

    private readonly Image _image = new() { Aspect = Aspect.AspectFit };
    private readonly PanGestureRecognizer _pan = new();
    private double _scale = 1;
    private double _startScale = 1;
    private double _x;
    private double _y;

    public ZoomImage()
    {
        IsClippedToBounds = true;
        _image.AnchorX = 0;
        _image.AnchorY = 0;
        Content = _image;

        var pinch = new PinchGestureRecognizer();
        pinch.PinchUpdated += OnPinch;
        GestureRecognizers.Add(pinch);

        var doubleTap = new TapGestureRecognizer { NumberOfTapsRequired = 2 };
        doubleTap.Tapped += OnDoubleTap;
        GestureRecognizers.Add(doubleTap);

        // Dragging is only switched on while zoomed, so it never fights the gallery's swipe.
        _pan.PanUpdated += OnPan;
    }

    public event EventHandler<bool>? ZoomChanged;

    public ImageSource? Source
    {
        get => (ImageSource?)GetValue(SourceProperty);
        set => SetValue(SourceProperty, value);
    }

    public bool IsZoomed => _scale > 1.01;

    private void OnSourceChanged(ImageSource? source)
    {
        _image.Source = source;
        Apply(1, 0, 0);
    }

    private void OnPinch(object? sender, PinchGestureUpdatedEventArgs e)
    {
        switch (e.Status)
        {
            case GestureStatus.Started:
                _startScale = _scale;
                break;

            case GestureStatus.Running:
                var scale = Math.Clamp(_scale + (e.Scale - 1) * _startScale, 1, MaxScale);
                // Keep the point between the fingers still while the scale changes.
                var originX = e.ScaleOrigin.X * Width;
                var originY = e.ScaleOrigin.Y * Height;
                var x = originX - (originX - _x) * scale / _scale;
                var y = originY - (originY - _y) * scale / _scale;
                Apply(scale, x, y);
                break;

            case GestureStatus.Completed:
            case GestureStatus.Canceled:
                if (_scale < 1.05)
                    Apply(1, 0, 0);
                break;
        }
    }

    private double _panStartX;
    private double _panStartY;

    private void OnPan(object? sender, PanUpdatedEventArgs e)
    {
        switch (e.StatusType)
        {
            case GestureStatus.Started:
                _panStartX = _x;
                _panStartY = _y;
                break;
            case GestureStatus.Running:
                Apply(_scale, _panStartX + e.TotalX, _panStartY + e.TotalY);
                break;
        }
    }

    private void OnDoubleTap(object? sender, TappedEventArgs e)
    {
        if (IsZoomed)
        {
            Apply(1, 0, 0);
            return;
        }

        var point = e.GetPosition(this) ?? new Point(Width / 2, Height / 2);
        Apply(DoubleTapScale, point.X - point.X * DoubleTapScale, point.Y - point.Y * DoubleTapScale);
    }

    private void Apply(double scale, double x, double y)
    {
        var wasZoomed = IsZoomed;

        // Never let the photo leave a gap at the edges.
        _scale = scale;
        _x = Math.Clamp(x, -Width * (scale - 1), 0);
        _y = Math.Clamp(y, -Height * (scale - 1), 0);
        if (double.IsNaN(_x)) _x = 0;
        if (double.IsNaN(_y)) _y = 0;

        _image.Scale = _scale;
        _image.TranslationX = _x;
        _image.TranslationY = _y;

        if (wasZoomed == IsZoomed)
            return;
        if (IsZoomed)
            GestureRecognizers.Add(_pan);
        else
            GestureRecognizers.Remove(_pan);
        ZoomChanged?.Invoke(this, IsZoomed);
    }
}
