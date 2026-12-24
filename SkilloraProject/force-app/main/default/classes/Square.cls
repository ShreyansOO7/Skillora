public class Square extends Shape {
    Decimal side;
    public Square(Decimal side) {
        this.side = side;
    }
    public override Decimal area() {
        return side * side;
    }
}